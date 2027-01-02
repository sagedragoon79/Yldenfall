# Pass 876 (art pass): the Everbloom's core is an eye, and the eye is its tell

**Why this pass.** Sean approved base A, the eye, for the core (his note on `everbloom-core-base-for-approval.png`, January 1, 2027, and again from the remote workbench). It was first in the queue.

## Audit

| What | Before |
| --- | --- |
| The body | The red ball of pass 753 with a blue ball on it and seven thin petals, baked in code |
| Its tell | The beam alone: the body only ringed its pupil with light |
| Its health | The stalk's wounds and the bar: the core looked the same with one vein left as with six |
| The Stillstone | Its heartbeat ran on through stopped time |

## Fix

- **A lidded eye hangs between the stalk's limbs**, laid together from painted parts: a frill that breathes, lids in five poses, a crystal ball that turns to look at the hero, and the light in its vessels.
- **The lids are the tell.** They narrow on the line for the whole of a beam's tell, and fly wide as the lance burns. A blink or a flinch never comes between.
- **Light runs in along its vessels as it aims**, and dims with each vein cut. Starved, the crystal goes out.
- **Its crystal is the color of its beam.** The room's light falls on the flesh only.

No damage, reach, tell time, hitbox or beam origin changed. Before (top left), then aiming, watching and firing: `shots/pass-876-the-eye.png`.

## PixelLab

44 generations, from the subscription: four sets of lids at 9 each, and the frill's 8 frames at 8. All of them kept, with no retake.

## Tests

- `tests/test_everbloom_core_art.gd` is written anew for the eye: the palette, a ball that fills the lids wherever it looks, the beam leaving the painted pupil, the lids through a tell, the light in the vessels, and the Stillstone. The tests of the old baked body went with it.
- New in `tools/art/test_tilegen.py`: `test_the_shipped_core_eye_is_fresh`.
- Mutation checks: a tell that doesn't narrow the lids, a ball that turns too far, light that comes late, a clock that runs in stopped time, and a picture off its eye. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.301. 8.9, 12.185 and 12.277 point to it. The guardian brief for the Veins says what the core looks like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The core warns with the part that strikes. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The core is painted. The Heart's body and the Tree's root still aren't. |
| Bosses | 10 | 99 | The second form of the last guardian is a creature now. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Heart's body (`EvilHeart`), from this eye: larger than the hero, with a face. In the same pass, drop the dash's afterimage inside a warning and keep the middle of its shell clear.
- The Tree's root (`TreeRoot`), painted with it.
- The Warden's waves should show which way they travel: foam along their path, and more gold on the lip (`wavegen.py`).
- The Thorn Yard, "a test room": break the rectangle, platforms of different heights, one landmark.
- The cracked king's rubble (`kings_hall.py`, `FALLEN`).
