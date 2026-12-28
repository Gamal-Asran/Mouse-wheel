# Mouse Compass

Open the [interactive map](graph.html) in a browser and search for a filename, method, or input action. Select a node to inspect its connections. The map loads the vis-network script from unpkg. The [report](GRAPH_REPORT.md) and [graph data](graph.json) work offline.

## Quick lookup

Run `tools/compass.py jump` from the project root. Use multiple terms such as
`tools/compass.py rider jump` to narrow the results. The command prints up to
six matches with file paths, line numbers, and up to three neighbors per match.
An incoming arrow identifies a caller or referring file. An outgoing arrow
points to a dependency or callback. A current map needs only Python 3.

## Where to make changes

| Task | Start here | Check |
| --- | --- | --- |
| Change the entry screen or start transition | [Game](../ui/startup/game.gd) and [menu](../ui/startup/start_menu.gd) | [Showcase tests](../tests/test_showcase.gd) |
| Tune acceleration, turning, grip, or boosts | [Drive](../entities/rider/drive.gd) on the Rider scene | [Ride tests](../tests/test_startup.gd) and [boost tests](../tests/test_showcase.gd) |
| Change jumps, falls, or recovery | [Rider](../entities/rider/rider.gd), [balance](../entities/rider/balance.gd), and [wheel chase](../entities/rider/wheel_chase.gd) | [Ride tests](../tests/test_startup.gd) |
| Adjust footwork, ears, or paw grip | [Riding steps](../entities/rider/riding_steps.gd), [ear motion](../entities/rider/ear_motion.gd), and [paw grip](../entities/rider/paw_grip.gd) | [Showcase tests](../tests/test_showcase.gd) |
| Change an obstacle gym trial | [Gym](../levels/ride_trial/gym/gym.gd) and [track geometry](../levels/ride_trial/gym/track.gd) | [Gym tests](../tests/test_gym.gd) |
| Edit a station or change its retry point | [Lane scene](../levels/ride_trial/practice_lane.tscn) and [station data](../levels/ride_trial/practice_lane.gd) | [Practice tests](../tests/test_practice.gd) |
| Change a tube, rim impact, or tunnel floor | [Precision tube](../levels/ride_trial/precision_tube.gd) and [rim hang](../entities/rider/rim_hang.gd) | [Tunnel tests](../tests/test_tunnel.gd) |

## Refresh the map

Queries check the generator, project.godot, and indexed source contents.
A changed, added, or removed source file or missing output triggers a rebuild.
To check without searching, run this command from the project root.

```sh
tools/compass.py --refresh
```

The [generator](../tools/compass.py) uses gdtoolkit to parse GDScript and [Graphify](https://github.com/Graphify-Labs/graphify) to build, cluster, and export the graph locally. The first rebuild uses uv to download Python dependencies. Use `tools/compass.py --force` after moving external assets or to replace damaged output. The script pins both tools independently of the Godot environment. No API key is required.

The scan starts at project.godot and the entities, levels, ui, and tests directories. It records literal resource paths, method definitions, direct calls within a script, named signal callbacks, and input references. Referenced external assets appear as endpoints. It skips add-on internals, generated files, editor data, and private folders. Dynamic calls, runtime node creation, and binary asset dependencies can be missing. Confirm usage in Godot before removing files.
