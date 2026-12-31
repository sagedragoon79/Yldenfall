# Pass 856: the Veins' shelves grow from the flower

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 855 grade names the Veins the weakest frame, for the second grade running: platforms, stalk, walls and backdrop "share one violet value band".

## Audit

| What | Before |
| --- | --- |
| The shelves | one strip of tiles at every length, its top at a mean light of 105, in the walls' own violet |
| What they stand on | thin squared posts and crossed sinew wires: the "wooden gate" and the "wire-braced table" of the grade. The same tables stood in the Throne and before the Heart |
| The arms they grow on | flat violet, with a drawn knot |
| Behind them | the walls and the stalk as light as the shelves' undersides |

## Fix

- **Four painted shapes**: a petal, a run of bud scales, a seed pod and a calyx. Each run is one picture cut to its length, and no shelf repeats either of the two over it where there is a choice.
- **The tread is pale**: a mean light of 153, against 23 to 33 for the walls and about 30 for the stalk.
- **The stalk's flesh and the zone's walls stand a step darker.**
- **Shelves stand on the flower's own stems**, and grow on one painted stem, bent.
- **The air's shade follows the tread**, not a box of cells.
- **The code that drew the strip's underside, the wire braces and the arms is gone.**

No layout, collision, vein, beam, timing or number changed. Before (left) and after: `shots/pass-856-veins.png`.

## PixelLab

Three pictures, from the subscription; the ledger has the cost of each. Two are used. The first picture of the stands came back at half size on a small canvas, and was asked for again at 512 px with the bud scales under it.

## Tests

- New: `tests/test_grown_shelf.gd` (six tests), `test_an_evercrown_shelf_is_a_whole_shape_with_a_pale_level_tread` and `test_the_shipped_evercrown_shelves_are_fresh`.
- Removed with the code they tested: the swollen underside, the sinew frame and the drawn arm's pixels.
- Changed: two shelves of the Veins have too little floor under one end for a stem, and are held from the other side. The painted-support test lets the Evercrown do that, and a new test asks that every shelf of the zone is held by something.
- Mutation checks: shapes that repeat, deep shapes on stems, an arm that widens, walls at their old tone, the old strip showing, and a tread in the body's tone. Each failed its own test. The deep shapes passed at first, by luck of the room's seed, so that test now tries six seeds in every room.

The result of the local suite is in the pull request.

## Bible

New 12.281; pointers from 12.34, 12.166, 12.186 and 12.276.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The way up the shaft is told by its light. |
| Art cohesion | 15 | 98 | The last zone's platforms are painted. The core's body still isn't. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Backdrops in coarser pixels than the sprites (Vorrhallow's kings, the Spires, the Windward Climb).
- The same blue arc and orange burst everywhere: a broken trailing edge, and a burst by what was struck.
- The core's body, once Sean picks a base.
- The Flooded Hall's tell: the glint covers the foe's head.
- The High Boughs' wood and leaves are more saturated than the foes in front of them.
- The storm's bolt over the Roost (`StormStrike`) is still plain lines and circles.
