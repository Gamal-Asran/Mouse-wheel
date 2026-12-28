# Graph Report - Mouse  (2026-12-28)

## Corpus Check
- 100 files · ~38,156 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 539 nodes · 1032 edges · 19 communities
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- test_startup.gd + test_tunnel.gd
- ride_trial.gd + project.godot
- test_courses.gd + test_course_obstacles.gd
- rider.gd + sugar_burst.gd
- riding_steps.gd + paw_grip.gd
- ice_track.gd + snow_02_diff_1k.jpg
- ride_audio.gd + coins.gd
- gym.gd
- movement_audio.gd + brake.wav
- wood_track.gd
- score_hud.gd + finish_screen.gd
- game.gd + start_menu.gd
- track.gd + rolling_tube.gd
- time_track.gd + speeder.gd
- course_track.gd + precision_tube.gd
- test_gym.gd + preview.gd
- wheel_chase.gd + timeout_dive.gd
- switchbacks.gd
- doughnut.gd

## God Nodes (most connected - your core abstractions)
1. `project.godot · ride_forward` - 33 edges
2. `gym.gd · setup` - 19 edges
3. `gym.gd · _finish` - 18 edges
4. `ice_track.gd · _road` - 13 edges
5. `rider.gd · _physics_process` - 12 edges
6. `rider.gd · _ride` - 12 edges
7. `rider.gd · _enter` - 12 edges
8. `wood_track.gd · build` - 11 edges
9. `ice_track.gd · build` - 10 edges
10. `wood_track.gd · _deck` - 10 edges

## Surprising Connections (you probably didn't know these)
- `test_course_obstacles.gd · test_new_tubes_launch_to_both_sides_and_freeze_the_clock` --references--> `project.godot · ride_forward`  [EXTRACTED]
  tests/test_course_obstacles.gd → project.godot
- `test_gym.gd · test_launch_and_airborne_hoop_boost` --references--> `project.godot · ride_forward`  [EXTRACTED]
  tests/test_gym.gd → project.godot
- `test_practice.gd · test_caramel_slows_and_belt_accelerates` --references--> `project.godot · ride_forward`  [EXTRACTED]
  tests/test_practice.gd → project.godot
- `test_showcase.gd · test_play_enables_controls_after_the_camera_arrives` --references--> `project.godot · ride_forward`  [EXTRACTED]
  tests/test_showcase.gd → project.godot
- `test_startup.gd · test_rider_rolls_and_brakes_on_the_launch_deck` --references--> `project.godot · ride_forward`  [EXTRACTED]
  tests/test_startup.gd → project.godot

## Import Cycles
- None detected.

## Communities (19 total, 0 thin omitted)

### Community 0 - "test_startup.gd + test_tunnel.gd"
Cohesion: 0.05
Nodes (57): balance.gd · advance, balance.gd · reset, drive.gd · advance, drive.gd · floor_surface, drive.gd · reset, drive.gd · throttle, drive.gd · tick, drive.gd · try_boost (+49 more)

### Community 1 - "ride_trial.gd + project.godot"
Cohesion: 0.07
Nodes (39): practice_lane.gd · _move_obstacles, practice_lane.gd · _physics_process, practice_lane.gd · contains_rider, practice_lane.gd · hint, practice_lane.gd · spawn_at, practice_lane.gd · spawn_at_distance, practice_lane.gd · station_at, ride_trial.gd · _add_deck (+31 more)

### Community 2 - "test_courses.gd + test_course_obstacles.gd"
Cohesion: 0.05
Nodes (24): victory_dance.gd · clock, victory_dance.gd · macarena, test_course_obstacles.gd · test_main_courses_exclude_practice_and_spin_in_the_marked_direction, test_course_obstacles.gd · test_new_tubes_launch_to_both_sides_and_freeze_the_clock, test_course_obstacles.gd · test_precision_ring_has_the_original_reactions_on_every_course, test_course_obstacles.gd · test_victories_use_distinct_moves_and_retry_restores_the_rig, test_courses.gd · test_barrel_deck_edges_and_side_walls_throw_outward, test_courses.gd · test_clock_warning_stops_after_bonus_and_retry (+16 more)

### Community 3 - "rider.gd + sugar_burst.gd"
Cohesion: 0.10
Nodes (43): rider.gd · _animate_ride, rider.gd · _can_react, rider.gd · _clear_jump_charge, rider.gd · _enter, rider.gd · _glide, rider.gd · _jump_crumbs, rider.gd · _land_crumbs, rider.gd · _on_bonked_floor (+35 more)

### Community 4 - "riding_steps.gd + paw_grip.gd"
Cohesion: 0.08
Nodes (37): ear_motion.gd · prepare, paw_grip.gd · _bend, paw_grip.gd · _process_modification_with_delta, paw_grip.gd · _ready, paw_grip.gd · flex, riding_steps.gd · _choreography, riding_steps.gd · _clear_expression, riding_steps.gd · _configure_leg (+29 more)

### Community 5 - "ice_track.gd + snow_02_diff_1k.jpg"
Cohesion: 0.11
Nodes (36): ice_track.gd · _bounce_off_pillars, ice_track.gd · _bridge_point, ice_track.gd · _broken_tube, ice_track.gd · _chute_point, ice_track.gd · _drift_turn, ice_track.gd · _fan, ice_track.gd · _ferry_dock_point, ice_track.gd · _finish_hint (+28 more)

### Community 6 - "ride_audio.gd + coins.gd"
Cohesion: 0.08
Nodes (19): coins.gd · _place, coins.gd · _process, coins.gd · build, coins.gd · collect, coins.gd · reset, course.gd · advance, course.gd · build, course.gd · reset_run (+11 more)

### Community 7 - "gym.gd"
Cohesion: 0.18
Nodes (28): gym.gd · _baffles, gym.gd · _boost, gym.gd · _broken_pipe, gym.gd · _bumper, gym.gd · _finish, gym.gd · _friction, gym.gd · _hazard, gym.gd · _hoop_shot (+20 more)

### Community 8 - "movement_audio.gd + brake.wav"
Cohesion: 0.11
Nodes (11): movement_audio.gd · _blend, movement_audio.gd · _hit, movement_audio.gd · _surface_contact, movement_audio.gd · _update_balance, movement_audio.gd · _voice, movement_audio.gd · advance, movement_audio.gd · balance, movement_audio.gd · compress (+3 more)

### Community 9 - "wood_track.gd"
Cohesion: 0.25
Nodes (24): wood_track.gd · _balance_plank, wood_track.gd · _barrel, wood_track.gd · _check_barrel_edge, wood_track.gd · _chevrons, wood_track.gd · _coin_line, wood_track.gd · _deck, wood_track.gd · _edge_lines, wood_track.gd · _finish_runway (+16 more)

### Community 10 - "score_hud.gd + finish_screen.gd"
Cohesion: 0.13
Nodes (21): run_score.gd · add, run_score.gd · finish, run_score.gd · flatten, run_score.gd · reset, finish_screen.gd · _button, finish_screen.gd · _goal, finish_screen.gd · _layout, finish_screen.gd · _light (+13 more)

### Community 11 - "game.gd + start_menu.gd"
Cohesion: 0.15
Nodes (19): game.gd · _begin, game.gd · _frame, game.gd · _process, game.gd · _ready, game.gd · _record_finish, game.gd · _return_to_menu, game.gd · _show_menu, game.gd · _unhandled_input (+11 more)

### Community 12 - "track.gd + rolling_tube.gd"
Cohesion: 0.18
Nodes (18): rolling_tube.gd · _shell, rolling_tube.gd · advance, rolling_tube.gd · build, rolling_tube.gd · launch, rolling_tube.gd · reset, spin_sign.gd · _finish, spin_sign.gd · build, spin_sign.gd · point (+10 more)

### Community 13 - "time_track.gd + speeder.gd"
Cohesion: 0.18
Nodes (18): time_track.gd · _bends, time_track.gd · _chain, time_track.gd · _final_hint, time_track.gd · _hourglass, time_track.gd · _passed, time_track.gd · _ramp, time_track.gd · _ring, time_track.gd · _split (+10 more)

### Community 14 - "course_track.gd + precision_tube.gd"
Cohesion: 0.16
Nodes (14): course_track.gd · add_precision_ring, course_track.gd · add_spinner, course_track.gd · build, course_track.gd · clad_spinner, course_track.gd · hint, course_track.gd · reset_run, course_track.gd · tick, precision_tube.gd · _check_pass (+6 more)

### Community 15 - "test_gym.gd + preview.gd"
Cohesion: 0.21
Nodes (9): preview.gd · _ready, preview.gd · _show_station, test_gym.gd · _key, test_gym.gd · before_each, test_gym.gd · test_activated_tiles_fall_then_retry_restores_them, test_gym.gd · test_all_starts_have_support_and_one_active_trial, test_gym.gd · test_barrel_rotation_is_continuous_past_quarter_turn, test_gym.gd · test_gym_navigation_and_reset (+1 more)

### Community 16 - "wheel_chase.gd + timeout_dive.gd"
Cohesion: 0.25
Nodes (7): timeout_dive.gd · _init, timeout_dive.gd · advance, wheel_chase.gd · _supported, wheel_chase.gd · feet, wheel_chase.gd · plan, wheel_chase.gd · skid, wheel_chase.gd · wheel_center

### Community 17 - "switchbacks.gd"
Cohesion: 0.44
Nodes (8): switchbacks.gd · _box, switchbacks.gd · _chevron, switchbacks.gd · _deck, switchbacks.gd · _paint, switchbacks.gd · _sign, switchbacks.gd · _solid, switchbacks.gd · build, switchbacks.gd · update_route

### Community 18 - "doughnut.gd"
Cohesion: 0.46
Nodes (7): doughnut.gd · _icing, doughnut.gd · _paint, doughnut.gd · _ready, doughnut.gd · _sprinkles, doughnut.gd · flatten, doughnut.gd · reset, doughnut.gd · roll

## Knowledge Gaps
- **120 isolated node(s):** `project.godot · gym_hoop`, `project.godot · gym_kitchen`, `project.godot · gym_spin`, `project.godot · gym_panic`, `balance.gd · advance` (+115 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 160 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)