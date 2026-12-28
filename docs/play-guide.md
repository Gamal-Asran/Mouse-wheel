# Play guide

Mouse is a Godot 4.7 prototype about riding a doughnut across suspended platforms.

From the repository root, run these commands to set up the tools and open the game.

```sh
tools/dev setup
tools/dev import
tools/dev run
```

Select **Play** or press **Enter** to start.

Use **W** or **Up Arrow** to accelerate and **S** or **Down Arrow** to reverse.
Steer with **A** and **D** or the left and right arrow keys. Hold **Space** to
charge a jump, then release it to launch. A short tap gives a low hop.
You can charge again in midair. Release before landing to jump on touchdown.
Hold **Shift** alone or with **W** to accelerate faster and reach 10 m/s
instead of 8 m/s. Release the drive keys to slow down. On ice, press **S**
to brake. Press **R** to retry or **Esc** to return to the menu.
Press **M** to mute or unmute the game, including during a victory dance.

## Ride the courses

Follow the chevrons to read the spin on each tube. Steer against the
bottom arrows to stay centered. Hit the rim and Mousey glides outward
until you press **R**. At a stationary orange precision ring, tap **Space**
on the gold stripe. Mousey ducks his ears on a close pass. Jump too high
or too low and he can catch the rim.

- **Wood** starts on a fenced ramp. Balance on the plank and seesaw, weave
  around the hammers, and countersteer in the rolling barrel. Touch a rim,
  a steep side wall, or a side edge of the barrel decks to launch outward.
  Mousey glides on the doughnut until you press **R**. Tap **Space**
  across the stumps and ride the turntables. Jump through the wooden ring
  and weave through the slalom tube. Jump through the precision ring.
- **Ice** starts with an S-curve and a frosted wheel in the half-pipe. Take the banked right
  turn wide to avoid the bumpers. Steer early through the slalom and into
  the gusts. Ride the bounce pad straight, then follow either row of coins
  up the tunnel wall to clear the holes. Jump through the ring, cross the Frost Bridge, and keep
  rolling uphill on the ferry until the gate opens.
- **Time Rings** starts the 4-second countdown at ring 1. Each of rings 2–11
  adds 3 seconds. Ride the jump ramp straight and keep moving on the falling
  tiles. At ring 6, take the wide right lane or the moving ring on the high
  left shortcut. Both share one reward. Rings 7 and 8 launch you over gaps on either side of a clockwork tube.
  Aim for the waist of the hourglass and steer against the moving bridge.
  Stay right past the sweeper and hop through the orange ring. Below 2 seconds, the countdown
  flashes red and ticks twice per second. At zero, Mousey kicks the doughnut
  over the edge and dives after it. The level restarts automatically.

## Earn stars

Finish a course to earn up to three stars. Keep the doughnut from flattening,
beat the target time, and reach the score goal. You can earn each star on a
different run. **Level Select** keeps earned stars and your fastest finish.

| Course | Finish under | Minimum score |
| --- | ---: | ---: |
| Wood | 29 s | 34 |
| Ice | 46 s | 33 |
| Time Rings | 30 s | 40 |

Each coin gives 1 point and each Time Rings gate gives 2 points. Flattening the doughnut
and sitting down costs 10 points. The time star and personal records use
elapsed time from the start of the ride. The longer layouts keep their
records separately from the original short courses.

At the finish, you gain 1 point per full second under the target, up to
5 points. The score star includes this bonus. Watch Mousey dance or press
**R** to retry immediately. The score appears on the left. Time bonuses
appear in green under the clock on the right.

## Try the obstacle gym

From the standalone Ride Trial, press **G** or open [Gym Preview](../levels/ride_trial/gym/preview.tscn)
in Godot and press **F6**. Use **1–4** for the combo trials, **B** and **G** to
browse all 18 trials, **T** to retry, and **R** to return to the main start.
See the [obstacle guide](obstacle-gym.md) for each trial.

## Try the practice platforms

In the standalone Ride Trial, press **P** or turn left from the starting deck. Press **P**
again to advance one station, **T** to retry the current station, and
**R** to return to the main start. Entering practice resets the run.

In the Godot FileSystem dock, open
[practice_world.tscn](../levels/ride_trial/practice_world.tscn) and press **F6**
to start at the hourglass. Open [practice_lane.tscn](../levels/ride_trial/practice_lane.tscn)
to edit the platforms. The practice world uses the same Ride Trial scene.
See the [playtest guide](platform-playtest.md) for station details.

## Keep your balance

Fast turns tilt the doughnut. Mousey leans the other way and raises both
arms. If the doughnut tips right, tap **A**. If it tips left, tap **D**.
Ease off as the wheel comes upright. Holding the correction can tip you
the other way. Brake before tight turns to reduce the risk.

If you lose balance, the doughnut tips flat and Mousey lands in the center.
If the doughnut stops on the platform, Mousey pounds it with both paws,
jumps, and lands back on the upright wheel. You keep your progress.
If the doughnut slips over the edge, Mousey stands, looks down, and dives
after it. The run restarts after the dive. Press **R** to restart at any time.

Hold **Space** to make Mousey hop into a grip. The doughnut stays on the
ground and compresses while you charge. Release **Space** to launch.

## Clear the sky course

Keep the wheel centered and hold **W**. Tap **Space** near the end of each
wide deck to land on the next beam. On each beam, start charging halfway
along the beam. Release at the gold stripe with the meter about half full.
Mousey wraps around the doughnut as it compresses, then springs upright.

Jump through the first ring. You can land and roll inside the second
obstacle, a tunnel. The mint boost pad between them gives you a short burst
of speed. Mousey folds his ears for a close pass. If he catches
either rim, he hangs briefly, lets go, and falls.

A head bump makes the ride wobble. If you jump forward from the tunnel
floor while unsteady, the hop falls short. Release all drive keys to stop.
When Mousey balances on one foot, press **W** again or countersteer to
recover. If Mousey sits down, you lose 10 points and keep your position.
After the tunnel, brake and turn right. Cross the narrow bridge at a
controlled speed. The faster you ride, the more the wind pushes you to the
right. Steer left to compensate.

Turn left at the end of the bridge. Follow the mint arrows around the three
barriers. Turn left again, accelerate along the runway, and release a
half-charged jump at the gold stripe. Release all drive keys as you land. Stop on
the finish deck to complete the run.

See [Compass](../compass/README.md) for the code map and [Development](development.md) for prerequisites, test commands, and
dependency versions.

See [Ring and tunnel setup](rim-reactions.md) for collision, animation, and tuning details.
