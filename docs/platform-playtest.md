# Mouse platform playtest draft

Keep Ride Trial as one test course. Test whether players enjoy choosing between carrying speed and staying in control. All ten prototype stations are playable. Their difficulty ratings remain predictions until playtesting.

## First experiment

Use the existing finish as the control. Approach the gold stripe on W and jump at half charge. Retry with Shift and a short tap. Release drive on landing. Ask the player to predict where Mousey will stop before the next run. If players consistently overshoot without knowing why, test two approach markings for different speeds before changing jump physics.

Turn left from the launch deck or press **P** to enter the lane. Use **P** to advance, **T** to retry from the nearest station start, and **R** to reset the course. The station order is A, B, D, C, G, H, I, E, F, J. The first versions below are design targets. In this build caramel covers the whole lane, the fork uses two parallel paths, and the ferry leads to one more hop.

### Measurements from Godot 4.7.2

At 60 physics ticks per second on level ground, the real rider traveled these distances in meters. Jump columns measure release through first floor contact. Stop measures release of drive at speed, with no reaction delay. A full charge takes 39 ticks.

| Approach | Tap (1 tick) | Half (20 ticks) | Full | Stop |
|---|---:|---:|---:|---:|
| W at 8 m/s | 5.47 | 8.40 | 11.47 | 1.39 |
| Shift at 10 m/s | 6.83 | 10.50 | 14.33 | 2.19 |
| Pad at 11 m/s on launch | 7.52 | 11.55 | 15.77 | 2.66 |

Allow another 2 m at normal speed or 2.5 m on Shift for a 0.25 s reaction. Airborne steering cannot correct the launch line. Show the landing before takeoff.

On the actual 6 m gap and 6 m finish deck, a scripted centerline run launched about 0.8 m before the lip and released drive 15 ticks after touchdown. W worked for charges of 7–25 ticks. Shift worked for 1–7 ticks. These are input windows under one setup, not player success rates. Releasing drive on the first tick of contact widened those ranges to 7–38 ticks on W and 1–20 on Shift. This gives a player who jumps too far a way to recover. Try a shorter charge before making the deck bigger.

## Station shortlist

Difficulty is a prediction from 1 (forgiving) to 5 (expert). Test the first four before rating moving obstacles. Give every surface a distinct pattern and silhouette that remains recognizable without color. Keep the mint chevrons exclusive to the existing boost.

| ID | Difficulty | First version | Decision and harder variation |
|---|---:|---|---|
| A | 1 | Hourglass deck, 12 m long, narrowing from 6 m to 3.5 m then widening | Line up early or correct at the waist. Narrow to 2.5 m. |
| B | 2 | Ribbed caramel strip, 5 m long, slows toward 5 m/s beside plain wood | Use the strip to set up a turn or take the faster outside line. Shorten the strip. |
| C | 2 | Octagonal landing, 8 m across, after a 3 m gap | Choose a short hop or an early launch. Offset the center by 1 m. |
| D | 3 | Straight 6 m speed lane, moving stripes add 2 m/s while on it, 9 m runout | Ride it or stay on wood for an easier stop. Reduce runout to 7 m. Compare against the existing boost pad and cut if it feels identical. |
| E | 3 | Shallow S bend, 4 m wide, two 12 m radius arcs | Ease off before the turn or countersteer. Reduce radius to 9 m. |
| F | 3 | Split around a raised divider with a wide detour and a straight 2.5 m shortcut | Trade safety for speed. Check that both routes see the merge. |
| G | 4 | Glazed straight, 7 m long, half steering grip and half stopping force, dry exit | Set direction before entry. Add a visible offset exit only after players understand sliding. |
| H | 4 | Side conveyor, 6 m long and 5 m wide, moving 1.5 m/s sideways | Enter upwind or cross quickly. Increase belt speed to 2 m/s. Compare with the wind bridge. |
| I | 4 | Sliding gate on solid ground, 4 s cycle with a 2 s opening | Wait on a safe stripe or maintain momentum. Shorten the opening to 1.5 s. |
| J | 5 | Ferry landing, 6 m square, traveling 1.5 m each side over a 5 s cycle, 4 m gap | Launch when the deck is approaching center. Increase travel before shrinking the deck. |

Skip random disappearing floors and blind jumps in this round. They make it hard to tell whether the player learned a useful correction. Keep the ring, tunnel, wind bridge, slalom and finish as comparisons. Avoid combining ice, wind and a moving landing in the same test.

## Decide what survives

1. Give five players of mixed experience a first attempt with visible course cues. Watch before giving tips. Record the first failure, what they think happened and what they change next. Offer five attempts and an optional replay after success.
2. Use the [scorecard](platform-playtest.csv) for each player and station. Keep experienced and new players separate. Record a skip or a quit even when there is no clear.
3. Start with these provisional targets. For an introductory station, aim for four of five players clearing within three tries. For a hard station, look for at least three clearing within five and clear improvement among the others. Check whether at least three choose another run or describe a different line they want to try.
4. **Pass** when the skill is distinct, players understand misses and the target fits. **Revise** when the camera hides a cue, collisions surprise players, or the attempt count misses the target. Change one variable and retest. **Cut** after two revisions if players still cannot explain a miss or another station creates the same decision more clearly.

### After testing

Group survivors by the skill players actually used. For each future level, introduce one idea on a safe deck, ask for a deliberate choice, give a breather, then combine it with one familiar skill. End with a recognizable payoff. For example, a speed level could start with a long safe runout, offer two routes around a bend, then finish with a choice between a fast hop and a controlled charged jump. Use the most common first mistakes to choose tutorial prompts. Leave the level count and tutorial order open until the trials are complete.

## Implementation notes and research

- Nintendo's [Function First interview](https://www.nintendo.com/en-za/Iwata-Asks/Iwata-Asks-Super-Mario-3D-World/Super-Mario-3D-World/2-Function-First-/2-Function-First--829525.html) describes prototyping broadly and discarding most ideas. Test the player decision before polishing a station.
- Maddy Thorson's [Celeste & Forgiveness](https://maddymakesgames.com/articles/celeste_and_forgiveness/index.html) explains small input allowances. If players consistently release Space just after the lip, compare a short grace window against the current queued jump. Check that it never causes an unintended second jump.
- Follow Godot's [collision shape guidance](https://docs.godotengine.org/en/stable/tutorials/physics/collision_shapes_3d.html). Use convex pieces for the waist and bends. A single hull would bridge missing floor. Check flat-wheel support at seams.
- Rider sets velocity directly. Apply grip and deceleration in its grounded drive logic, and restore defaults on exit and reset. Use [StaticBody3D](https://docs.godotengine.org/en/stable/classes/class_staticbody3d.html) for belts and [AnimatableBody3D](https://docs.godotengine.org/en/stable/classes/class_animatablebody3d.html) for traveling decks. Test [platform velocity on departure](https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html) before tuning gaps. Check wheel spin relative to the deck and seated recovery while it moves.
