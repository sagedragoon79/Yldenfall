# Pass 879 (art pass): a warning and its blow are two different things

**Why this pass.** First and second in the pass 878 grade: a still of the core's beam can't say whether it is a warning or live, and Skyrend's dive has no clear target. There were no new notes from Sean.

## Audit

| What | Before |
| --- | --- |
| The beam's tell | A filled band of pale blue, in the lance's own color, over the hero |
| The mark on the ledge | Blue, among the ledge's own blue lights |
| Skyrend's way down | A few violet threads and falling feathers, nearly flat on a shallow slant |
| Her landing mark | Pale storm light, the color of the blow |
| The rain | As strong in front of her tell as at any other time |

## Fix

- **The beam's tell is one thin line of gold**, behind the hero, down the middle of the dark. It brightens from the eye to the rock as the time runs out. Only the lance is filled, and only the lance is blue.
- **Skyrend's way down is a dark lane with talon strokes of gold in it**, pointed the way she will fall, behind the hero.
- **Her landing mark is one gold shape.** It turns to storm light only when she stoops, and the wind blows only then.
- **The rain thins to a quarter while she aims.**

No damage, reach, tell time, width, hitbox or sound changed. Before (left) and after: `shots/pass-879-gold-and-blow.png`.

Tried and left: a jagged beam line (live lightning), two gold edges on the lane (strings tied to her feet), and one unbroken line (a rope).

## PixelLab

None spent. Everything here is drawn by the two shaders.

## Tests

- New: `test_a_beams_tell_is_gold_behind_him_and_its_lance_is_light_before_him` and `test_the_dive_is_warned_in_gold_behind_him_and_the_rain_thins_for_it`.
- Changed: the stoop's wind test also reads the lane.
- Mutation checks: a tell drawn in front of the hero, a blue tell, rain that never thins, a lane in front of the hero, and a lane that isn't told where she lands. Each fails its test, and an unchanged copy passes all three.

The result of the local suite is in the pull request.

## Bible

New 12.304. 12.277, 12.278, 12.291 and 12.303 point to it, and the guardian briefs follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Two warnings no longer look like their blows. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The last two old tells but one are in the one gold. |
| Bosses | 10 | 99 | Skyrend's dive has a path and a target. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Heart's face, if Sean approves its base.
- The Threshold's spike marks: heavier, filled, and the floor lit under them.
- Skyrend's wings: one feathered mass at the root, so they don't bend like jointed arms (`skyrend_parts.py`).
- The Heart's warning: run the floor's crack to the full reach of the mark.
- The Thorn Yard, "a test room": break the rectangle, vary the platforms, one landmark.
