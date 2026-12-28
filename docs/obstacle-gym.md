# Obstacle gym

Press **G** while riding to try the new obstacles in Ride Trial. Only one gym trial runs at a time, beyond the original practice lane. Entering it resets the current run. A fall restarts the same trial.

In Godot, open [preview.tscn](../levels/ride_trial/gym/preview.tscn). Select **GymPreview** in the Scene dock, choose **Station** in the Inspector, and press **F6** to play. The editor shows the starting arrangement. The preview generates its geometry from [gym.gd](../levels/ride_trial/gym/gym.gd) and [track.gd](../levels/ride_trial/gym/track.gd).

| Key | Action |
| --- | --- |
| 1, 2, 3, 4 | Open the corresponding combo directly |
| G or P in the gym | Next trial |
| B | Previous trial |
| T | Rebuild the current trial and reset its timing |
| R | Return to the main start |

The four combos come first. For each trial, decide whether to keep, change, or cut it. Record the number and what you wanted to do differently after a miss.

| # | Trial | What to try |
| --- | --- | --- |
| 01 | Hoop Shot | Ride the conveyor up the ramp, boost through the hoop, then bank around the bumper in the half-pipe. |
| 02 | Kitchen Gauntlet | Counter the fan on the narrow bridge and time the hammer swing. |
| 03 | Spin Cycle | Countersteer through the spinning barrel. Adjust as each of the three discs reverses the previous spin. |
| 04 | Panic Run | Keep moving as tiles drop. Charge at the last tile and clear the sweeper. |
| 05 | Broken Pipe | Enter near the center, then bank left or right before the floor disappears. |
| 06 | Orbit | Time the ramp launch to thread three swaying hoops. |
| 07 | Iris | Wait for the two shutter panels to move apart. |
| 08 | Baffles | Slow down to weave past the three walls inside the pipe. |
| 09 | Seesaw | Roll across the hinge and watch the far end tip down. |
| 10 | Spring Run | Let the spring launch you through the ring. Line up for the narrow rail. |
| 11 | Stepping Stones | Use short hops between staggered circular pads. |
| 12 | Friction | Compare steering on ice, slowing in honey, and bouncing on rubber. |
| 13 | Lift | Roll onto the platform and release drive while it carries you across and up. |
| 14 | Pistons | Wait out the side pushers, then follow the wave of floor gates. |
| 15 | Pinball | Glance off the bumpers or pick a clear line down the slope. |
| 16 | Uphill | Switch lanes between the rolling balls. |
| 17 | Rope Bridge | Match the lateral sway of the suspended deck. |
| 18 | Corkscrew | Ease off the throttle and follow the descending banked curve to the mint landing. |
