# Pass 880 (art pass): a warning is broken, and only a blow is whole

**Why this pass.** First and second in the pass 879 grade: the core's beam tell was read as a warning only 55% of the time, and the Heart's shell looked like the hero's own shield. There were no new notes from Sean.

## Audit

| What | Before |
| --- | --- |
| The beam's tell | One unbroken line of gold from the eye to the rock, with a burst where it ends |
| The Heart's warning | A closed gold rim over a crust of earth: a dome |
| The Heart's burst | A smooth, round shell of glass: a bubble, with the struck hero inside |

## Fix

- **The beam's tell is a file of gold strokes** with air between them, each pointed the way the lance will go. They light from the eye to the rock.
- **Nothing breaks at the rock** until the lance lands.
- **The Heart's warning is roots that stand apart**, each with its point on the edge of the blow, over darkened air. The points light from the ground to the crown.
- **The burst is glass driven outward**, where the roots pointed. The eye and a struck hero show through the middle.
- **A crystal seed wears the same shell.**

No damage, reach, tell time, width, hitbox or sound changed. Before (left) and after: `shots/pass-880-broken-and-whole.png`.

## PixelLab

None spent. Everything here is drawn by the two shaders.

## Tests

- New: `test_a_beams_tell_is_broken_and_bursts_nowhere` and `test_the_bursts_reach_shows_from_the_first_frame_and_is_never_a_ring`, which replaces the test for a closed edge (12.284).
- Changed: the shell's earth, light and color tests read the new lines.
- Mutation checks: an unbroken line, a burst at the rock during the tell, a blue stroke, a ring in the tell, roots that grow with the time, roots with no gaps, and a burst short of its edge. Each fails its test, and an unchanged copy passes.

The result of the local suite is in the pull request.

## Bible

New 12.305. 12.277, 12.284, 12.300 and 12.304 point to it, and the guardian briefs follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A warning has gaps, and a blow has none. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The two Everbloom fights warn in one way. |
| Bosses | 10 | 99 | The Heart's burst goes outward and shows whom it struck. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Heart's face, if Sean approves its base.
- The Warden's waves: hollow until they come, then bright water and spray (`wavegen.py`).
- Skyrend's wings: feather the pale arms, and darken the far wing (`skyrend_parts.py`).
- The Threshold's spike marks: heavier, filled, and the floor lit under them.
- The Thorn Yard: break the rectangle, vary the platforms, one landmark.
