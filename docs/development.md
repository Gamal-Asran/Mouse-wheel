# Development

The verified environment uses Ubuntu 26.04.1 LTS, Godot 4.7.2, Python 3.14.4,
Git 2.53.0, and uv 0.13.8. You need Bash 4.4 or later, GNU coreutils, Godot
4.7.2, Python 3.14, and uv. Set `GODOT_BIN` if the engine executable is
outside your `PATH`. Set `PYTHON_BIN` to select a Python 3.14 interpreter.

Run the commands from the repository root. The wrapper uses this directory as
its working directory even when launched from elsewhere.

| Command | Purpose |
| --- | --- |
| `tools/dev setup` | Create `.venv/` and sync the hash-pinned Python packages. |
| `tools/dev import` | Import resources using the headless Godot editor. |
| `tools/dev validate` | Lint and check formatting for project GDScript, then parse each script with the installed Godot engine. |
| `tools/dev run` | Launch the game in a window. Close the window to exit, or set `RUN_TIMEOUT` to change the 30-minute limit. |
| `tools/dev smoke` | Launch the configured entry scene headlessly for 10 iterations. |
| `tools/dev test` | Run GUT headlessly and save a JUnit XML report. |
| `tools/dev screenshot` | Capture a PNG from a rendered Godot session using Movie Maker mode. A working graphical session is required. |

Import before the first validation, smoke test, or GUT run on a fresh checkout.
Godot extracts the rider textures from the model during import. Git ignores
the generated PNGs and their import metadata.
To format a script, run `.venv/bin/gdformat path/to/script.gd`. GUT discovers
`test_*.gd` files under `tests/`. The CLI runs GUT directly, and you can
enable its editor plugin for interactive use.

The wrapper stores logs, reports, and screenshots under `.local/logs/` and
prints the paths you need. CLI Godot sessions use `.local/godot/` for settings,
user data, and caches. The GDScript Toolkit uses its standard per-user grammar
cache.

The wrapper checks the output for Godot errors because some engine errors don't
set a failing exit status. A headless pass confirms startup and test execution.
To verify visuals, open the PNG that the screenshot command prints. The `run`
and `screenshot` commands accept additional Godot flags.

## Pinned tools and skills

| Dependency | Pin | Use |
| --- | --- | --- |
| [GUT](https://github.com/bitwes/Gut/releases/tag/v9.7.1) | `9.7.1` (`aeb5d4f3f7f0a6c9b5e178876d6c99b791fda605`) | Godot 4.7 test runner, vendored in `addons/gut/`. |
| [GDScript Toolkit](https://pypi.org/project/gdtoolkit/4.8.0/) | `4.8.0` | `gdlint` and `gdformat`, installed locally from the lock in `tools/requirements.txt`. |
| [haxqer/godot-skill](https://github.com/haxqer/godot-skill/tree/v0.5.0) | `v0.5.0` (`037c03e9858ae748bf66c010aeb9942dbe9b93d6`) | Godot asset and scene inspection, validation, and automation. |
| [pbzona/godot-skills](https://github.com/pbzona/godot-skills/tree/0ad8f3c58d54580a57a1a6de3cd345a1d9376e3d) | `0ad8f3c58d54580a57a1a6de3cd345a1d9376e3d` | `godot-game-architecture` for scene flow and state ownership, and `game-mechanics-design` for player-facing mechanics. |

The vendored dependencies retain their upstream license notices.
[godot-cli v0.32.0](https://github.com/unabated-games/godot-cli/tree/v0.32.0)
supports Godot 4.7.2. It is optional and overlaps with the installed Godot
skill's scene editing tools.
