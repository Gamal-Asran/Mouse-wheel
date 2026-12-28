# Ring and tunnel setup

## Place an obstacle

1. Instance `levels/ride_trial/ring.tscn` or `levels/ride_trial/tunnel.tscn`.
   Place the origin at the center of the opening. The rider enters from
   local positive Z and travels toward negative Z.
2. Set **Opening Radius** and **Length** on the root before the scene enters
   the tree. Keep the node scale at 1. For a level tunnel, set the center
   height to the desired floor height plus the opening radius.
3. In Ride Trial, use `_add_tube()` in course order so the trial tracks
   passage, moves the camera, and restores the obstacle on reset. The
   trial checks progress along negative world Z.

The ring has a radius of 1.54 m and a length of 0.54 m. Its solid wall
remains a hazard. The tunnel has a radius of 1.62 m and a length of 3.2 m.
Its floor is 0.58 m above the adjacent decks. Both scenes generate 48
tangential box colliders in `precision_tube.gd`. Only the ring belongs
to the `tube_rim` group. Keep **Drivable** enabled on the tunnel.

## Inspect contact zones

In the running scene, open the **Remote** scene tree and select the obstacle.
Turn on **Debug > Visible Collision Shapes** to see the boxes. The four
`Area3D` children monitor bodies on layer 1. They don't block the rider.
The script checks the rider's local height, lateral offset, and projected
jump against the curved opening to distinguish overlapping areas.

| Area | Reaction |
| --- | --- |
| `BottomRimGrabZone` | The wheel falls short and Mousey can reach the lower lip. |
| `TopRimGrabZone` | A deep upper hit catches the top lip. |
| `HeadBonkZone` | A glancing head hit deflects the mounted rider downward. |
| `EarProximityZone` | The head clears but the upright ears need to fold. |

## Tune the rider

Select **Rider** in the Inspector. Godot displays the exported GDScript
names in title case. The corresponding script properties use snake case.

| Group | Properties |
| --- | --- |
| Balance and clearance | `idle_body_wiggle`, `idle_step_speed`, `idle_balance_sway`, `ear_duck_trigger_margin` |
| Rim hang | `rim_hang_duration`, `detached_donut_slowdown_factor` |
| Unstable ride | `wobble_sensitivity`, `unstable_wobble_amplitude`, `unstable_recovery_duration`, `weak_jump_multiplier`, `donut_flatten_scale`, `donut_flatten_duration`, `unstable_flatten_penalty` |

Durations use seconds. The recovery timer starts after the 0.16 s stagger.
Its minimum is the estimated crossing time plus 0.20 s. The weak jump
uses 24% of the charged impulse and retains 32% of horizontal velocity.
The flatten duration controls the compression phase. The sit and remount
bring the whole sequence to 2.7 times that duration. Keep all three
scale components positive.

## Replace procedural poses

- `entities/rider/rider.gd` owns the state, transitions, input, collision
  capsule, and reset. Keep those events in physics when replacing a pose.
- `riding_steps.gd` layers idle and ear motion over the riding pose. Replace
  `hang_from()`, `recoil()`, `stumble()`, or `slump()` with your own clips.
  Disable the corresponding procedural bone writes for the clip's duration.
  Keep the wrist targets for hand placement and the camera-relative neck
  rotation for the final look.
- `ear_motion.gd` creates two relative blend shapes from the existing skin
  at runtime. The ear masks use this GLB's bind coordinates. For a different
  rig, replace the masks or drive authored ear bones or blend shapes.
- `rim_hang.gd` advances the detached wheel independently of the hanging
  character. It uses the obstacle dimensions and gravity. The wheel stays
  a visual child of the stationary rider during the sequence.
- `doughnut.gd` applies squash in rider space. `ride_trial.gd` owns the
  camera, HUD, and per-run points. Points start at zero, can go negative,
  and reset on a full restart. The sit deducts points once and preserves
  course progress.

The poses use the existing rig and procedural animation. No imported clip
or GLB changes are required.

## Tune the showcase

Open `ui/startup/game.tscn` to run the full entry sequence. The **Course**
property selects the live trial. The menu keeps the rider in idle and blocks
driving until the camera finishes its 0.94 s orbit. Play emits
`play_requested`. The entry scene emits `ride_started` when control returns.
Open `levels/ride_trial/ride_trial.tscn` directly to skip the menu during tests.

### Balance and falls

After a bonk, stopping on the tunnel floor starts `ONE_LEG_BALANCE`. The
doughnut tilts to 73 degrees while Mousey plants one foot on the upper rim.
Press **W** without braking or steer against the lean within 0.82 s to
recover. Otherwise, `DONUT_FLATTEN_SIT` continues the tilt into a slump and
deducts the penalty once. A lighter one-leg pose also blends in during a
hard turn. The original hard-turn remount and edge chase remain separate.

For a normal drop, `SALUTE_FALL` starts after the rider reaches the descent
threshold and a downward ray ahead finds no landing. **Fall Pose** defaults
to **Shrug**. Mousey stays upright, glances down, opens both palms, and tilts
his head. **Salute** uses a longer reach for the right glove. Both poses keep
the feet planted. Rim hangs, scripted dives, and weak exits retain their
own animations.

| Rider or Drive property | Default | Effect |
| --- | --- | --- |
| `fall_pose` | Shrug | Select Shrug or Salute for free fall. |
| `salute_fall_speed` | 3.4 m/s | Minimum downward speed for either gesture. |
| `tilt_near_flat_angle` | 73° | Target bank before the slump. |
| `one_leg_balance_duration` | 0.82 s | Time to save the ride. |
| `step_speed_per_wheel_rad` | 0.24 | Full strides per radian of measured wheel travel. |
| `sugar_min_jump_count`, `sugar_max_jump_count` | 1, 10 | Bounds for a charge-scaled release puff. |
| `sugar_min_land_count`, `sugar_max_land_count` | 1, 12 | Bounds for a landing puff. Counts use squared impact strength. |
| `sugar_impact_velocity_max` | 8 m/s | Downward speed for a full landing puff. |
| Drive · `boost_speed_add`, `boost_max_speed` | 3.5, 11 m/s | Added forward speed and speed limit during a surge. |
| Drive · `boost_duration`, `boost_cooldown` | 0.42, 1.2 s | Hold time and minimum interval between boosts. |

The wheel uses signed ground displacement divided by radius. At the default
radius, 8 m/s produces about 3.7 strides per second. Braking fades the stride
weight, and free spin in the air doesn't advance the feet. The charge still
takes 0.65 s. Ear folding blends in faster than it releases. A rim catch
takes 0.19 s and release takes 0.14 s. The head flinch lasts 0.16 s before
the damped wobble.

### Place a speeder

Add an `Area3D` with `levels/ride_trial/speeder.gd` at deck surface height.
Point local negative Z down the lane. The script builds the trigger, gold
rails, and three animated mint chevrons. The pad after the ring leaves room
to line up with the next beam. A grounded forward crossing triggers one
flash. Leaving the pad rearms it, and the rider cooldown also covers
adjacent pads. Release the drive keys to cancel the surge.

### Connect future audio

The following signals belong to Rider. No audio assets or players are
required. `sugar_burst.gd` listens only to the two movement events. It
creates short-lived world-space bursts. Charging, idling, and rolling
don't start an emitter.

| Signal | Payload or timing |
| --- | --- |
| `jump_released(charge_ratio)` | Charge fraction when a grounded jump launches. |
| `landed(impact_speed)` | Downward speed immediately before floor contact above 1 m/s. |
| `boost_triggered(speed)` | Forward speed after clamping. |
| `salute_fall_started` | Once on normal fall entry, for either selected pose. |
| `one_leg_balance_started` | Once when the timed save window opens. |
