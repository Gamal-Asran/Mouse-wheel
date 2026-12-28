# Mouse development guide

Use the installed Godot 4.7 engine and native Godot APIs. Check uncertain APIs
against the installed version with the engine class reference or `--doctool`.
Preserve the user's existing editor sessions and running processes.

Review the supplied reference footage and screenshots before making gameplay
or visual design decisions. Use original assets and layouts for Mouse.

## Project structure and ownership

- `project.godot` defines input actions and starts `ui/startup/game.tscn`.
  The startup wrapper owns the menu, camera handoff, and control enablement.
- `entities/rider/rider.tscn` composes Drive, Mouse, and Wheel. Tune movement,
  surfaces, and boosts on Drive. Keep jump, crash, and recovery transitions in
  `rider.gd`. Use `reset_at()` for a new start pose so listeners see the final
  transform. Keep visual posing in the Mouse and Wheel components.
- `levels/ride_trial/ride_trial.tscn` owns the course, HUD, and follow camera.
  Run `practice_world.tscn` with F6 to start at the practice entrance. Edit
  geometry in `practice_lane.tscn`. Keep `practice_lane.gd` station distances
  in ascending local X order and verify that each shortcut lands on solid ground.
  P advances, T retries, and R resets the full run.
- `levels/ride_trial/gym/preview.tscn` previews the obstacle gym. Keep its
  Station dropdown aligned with the trial order in `gym.gd`. Build shared
  geometry in `track.gd`. Check editor previews and `tests/test_gym.gd`.
- Keep scenes, scripts, and resources together by feature. Use `tests/` for GUT
  coverage. Keep vendored add-ons and their license files in `addons/`.
- `texture/` contains source assets, import settings, and model credits.
  Check scene references, imported dependencies, and open editor tabs before
  moving assets. Keep generated captures and temporary scripts in `.local/`.
- `tools/dev` runs the development commands. See `docs/development.md` for
  prerequisites and dependency pins.

## Use Compass first

- For code navigation, run `tools/compass.py <term>` before broad searches.
  Try `tools/compass.py ride_accelerate` or `tools/compass.py practice retry`.
  Read only the relevant lines at the returned paths. Arrows show incoming
  and outgoing connections. Avoid dumping the graph or report into context.
- Lookups automatically refresh stale data. If a lookup misses a dynamic
  reference or fails, search the relevant feature directory and verify in
  source. See [Compass](compass/README.md) for coverage and troubleshooting.
- After editing indexed files, run `tools/compass.py --refresh` before handing
  off. It skips unchanged inputs. Use `--force` for a damaged map or changes
  to asset paths outside the indexed folders. Keep `compass/.gdignore` and
  regenerate the map, report, and fingerprint together.

## Commands

Run `tools/dev setup` after cloning, then `tools/dev import` after adding or
changing importable resources. Use `tools/dev run` to launch the game.
Run `tools/dev validate`, `tools/dev smoke`, and `tools/dev test` to verify
changes. Use `tools/dev screenshot` to capture a rendered frame for visual changes.
Read the command summary first and open the relevant log only when needed.

## Skills

Load skills and their references only when relevant. See `.agents/skills/`
for `godot` (engine inspection and automation), `godot-game-architecture`
(scene flow and state ownership), and `game-mechanics-design` (player choices
and gameplay loops).

## GDScript

Use static types for parameters, returns, and state. Prefer composition where it
keeps responsibilities clear. Keep gameplay rules separate from presentation
when practical. Add abstractions and optimizations when the project needs them.
Retain resource UID sidecar files in Git.

## Git and definition of done

Keep `main` runnable. Use feature branches for significant work, review diffs
before committing, and keep commits atomic and descriptive. Preserve existing
changes and seek approval before destructive operations or pushing to a remote.

A significant change is done after you run the relevant import, validation,
smoke test, and GUT tests through their usual entry points. Review the runtime
output and inspect a rendered frame for changes that affect visuals. Report any
verification gap before calling the change complete.
