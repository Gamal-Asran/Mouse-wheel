#!/usr/bin/env python3
# /// script
# requires-python = ">=3.12"
# dependencies = ["graphifyy==0.9.134", "gdtoolkit==4.8.0"]
# ///
"""Build Mouse's Graphify map from explicit Godot dependencies and local calls."""

import argparse
import hashlib
import json
import os
import subprocess
import sys
import re
from collections import Counter
from pathlib import Path

OUT = Path("compass")
OUTPUTS = ("graph.json", "graph.html", "GRAPH_REPORT.md")
STAMP = OUT / "sources.sha256"


def sources():
    files = [Path("project.godot")]
    for directory in ("entities", "levels", "ui", "tests"):
        files.extend(sorted(p for p in Path(directory).rglob("*")
                            if p.suffix in {".gd", ".tscn", ".gdshader", ".tres"}))
    return files


def fingerprint(files):
    digest = hashlib.sha256()
    for path in [Path("tools/compass.py"), *files]:
        digest.update(str(path).encode() + b"\0")
        digest.update(path.read_bytes() + b"\0")
    return digest.hexdigest()


def collect(files):
    from gdtoolkit.parser import parser

    nodes, edges = {}, []

    def node(path, method="", line=1):
        key = path + ("::" + method if method else "")
        label = Path(path).name + (" · " + method if method else "")
        nodes[key] = dict(id=key, label=label, source_file=path,
                          source_location=f"L{line}", file_type="code")
        return key

    def edge(source, target, relation, line):
        edges.append(dict(source=source, target=target, relation=relation,
                          source_file=source.split("::")[0], source_location=f"L{line}",
                          confidence="EXTRACTED", weight=1.0))

    actions = {}
    words = 0
    for file in files:
        source = node(str(file))
        text = file.read_text()
        words += len(text.split())
        lines = text.splitlines()
        for line, content in enumerate(lines, 1):
            if file.name == "project.godot" and re.fullmatch(r"\w+=\{", content):
                action = content.split("=")[0]
                actions[action] = node(source, action, line)
                edge(source, actions[action], "defines", line)
            for target in re.findall(r'["\']res://([^"\']+)["\']', content):
                if Path(target).is_file():
                    edge(source, node(target), "references", line)
        if file.suffix != ".gd":
            continue
        tree = parser.parse(text, gather_metadata=True)
        methods = {str(fn.children[0].children[0]): fn
                   for fn in tree.find_data("func_def")}
        for name, fn in methods.items():
            method = node(source, name, fn.meta.line)
            edge(source, method, "defines", fn.meta.line)
            for line in range(fn.meta.line, min(len(lines) + 1, fn.meta.end_line)):
                content = lines[line - 1]
                for literal in re.findall(r'"(\w+)"', content):
                    if literal in actions:
                        edge(method, actions[literal], "references", line)
                for callback in re.findall(r"\.connect\((\w+)\)", content):
                    if callback in methods:
                        edge(method, source + "::" + callback, "connects", line)
            for call in fn.find_data("standalone_call"):
                callee = str(call.children[0])
                if callee in methods:
                    edge(method, source + "::" + callee, "calls", call.meta.line)
    return dict(nodes=list(nodes.values()), edges=edges), words


def build_map(files, fingerprint_value):
    from graphify import analyze, build, cluster, export, report

    out = OUT
    out.mkdir(exist_ok=True)
    (out / ".gdignore").touch()
    extraction, words = collect(files)
    graph = build.build_from_json(extraction, directed=True, dedup=False)
    undirected = graph.to_undirected()
    groups = cluster.cluster(undirected)
    labels, scores = {}, {}
    for group, members in groups.items():
        names = Counter(Path(graph.nodes[n]["source_file"]).name for n in members)
        labels[group] = " + ".join(name for name, _ in names.most_common(2))
        scores[group] = cluster.cohesion_score(undirected, members)
    export.to_json(graph, groups, str(out / "graph.json"), community_labels=labels, force=True)
    export.to_html(graph, groups, str(out / "graph.html"), community_labels=labels)
    summary = report.generate(undirected, groups, scores, labels, analyze.god_nodes(undirected),
                              analyze.surprising_connections(undirected, groups),
                              {"total_words": words, "total_files": len({n["source_file"] for _, n in graph.nodes(data=True)})},
                              {}, "Mouse")
    (out / "GRAPH_REPORT.md").write_text(summary)
    STAMP.write_text(fingerprint_value + "\n")
    print(f"{len(graph)} nodes, {graph.number_of_edges()} edges, {len(groups)} groups")


def lookup(query):
    data = json.loads((OUT / "graph.json").read_text())
    nodes = {n["id"]: n for n in data["nodes"]}
    terms = query.lower().split()

    def score(key):
        symbol = key.split("::")[-1].split("/")[-1].lower()
        return (symbol != query.lower(), not all(t in symbol for t in terms), len(key), key)

    matches = [key for key in nodes if all(t in key.lower() for t in terms)]
    if not matches:
        print("No match. Try a shorter term or check the feature directory.")
        return
    for key in sorted(matches, key=score)[:6]:
        item = nodes[key]
        symbol = key.partition("::")[2]
        print(f"{item['source_file']}:{item['source_location'][1:]} {symbol}".rstrip())
        related = []
        for link in data["links"]:
            if link["relation"] == "defines":
                continue
            if link["source"] == key:
                related.append("→ " + nodes[link["target"]]["label"])
            elif link["target"] == key:
                related.append("← " + nodes[link["source"]]["label"])
        if related:
            print("  " + " | ".join(related[:3]))


def main():
    os.chdir(Path(__file__).resolve().parents[1])
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("terms", nargs="*", help="Search paths, methods, or input actions")
    cli.add_argument("--refresh", action="store_true", help="Refresh only if needed")
    cli.add_argument("--force", action="store_true", help="Rebuild even if current")
    cli.add_argument("--build", action="store_true", help=argparse.SUPPRESS)
    args = cli.parse_args()
    if not (args.terms or args.refresh or args.force or args.build):
        cli.print_help()
        return
    files = sources()
    signature = fingerprint(files)
    if args.build:
        build_map(files, signature)
        return
    if (args.force or not STAMP.exists() or STAMP.read_text().strip() != signature
            or not all((OUT / name).is_file() for name in OUTPUTS)):
        env = os.environ.copy()
        env.setdefault("UV_CACHE_DIR", str(Path(".local/uv-cache").resolve()))
        result = subprocess.run(["uv", "run", "--no-project", "tools/compass.py", "--build"], env=env)
        if result.returncode:
            sys.exit("Compass refresh failed. Check the source directly.")
    elif args.refresh:
        print("Compass is current.")
    if args.terms:
        lookup(" ".join(args.terms))


if __name__ == "__main__":
    main()
