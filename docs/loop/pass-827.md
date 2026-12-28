# Pass 827: the Marsh Road stands round the scribe's punt

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grade of pass 826 names the Marsh Road
the weakest frame.

## Audit

| What | Before |
| --- | --- |
| Frame | 40x23 tiles in a view of 60x34: over half the picture was wall |
| Roof and floor | one ruled line each |
| Landmark | none: the brightest thing was the fire seal |
| Story | the tablet says "a scribe drowned on the perch above, still holding his scroll"; there was a scroll on a trestle, and no scribe |

## Fix

- **The room fills the view** (60x34), in the map cell it had (`screens: 1, 1`).
- **The scribe is the landmark**: his punt, left level in the fork of a dead bog oak when the flood went down. He sits in it by his lamp, and the Deluge scroll lies at his hands.
- **The punt is a deck you stand on.** A new room header, `deck:`, names planks that a set piece draws itself.
- **Three lamps that light a floor**: the scribe's, one at the far end of the spikes, one by the Puffcap.
- **What was played is kept**: the scroll before the seal, the chest, the spikes and their boards, all three foes, and both doors. Old saves keep the scroll and the chest.

Changed by eye: the first step to the punt hung on a post to the roof (moved onto the knoll), the shelf over the way east was a ruled square (its underside slopes
now), and the spikes and the Puffcap sank in the fog (a lamp each).

Found by the reachability checks and fixed: the shelf had three rows of air over it, so the chest could not be reached.

PixelLab: 25 generations (subscription), one picture, kept at the first try.

Before and after: `shots/pass-827-marsh-road.png`.

## Tests

- New: `test_the_marsh_road_stands_round_the_scribes_punt`, `test_the_scribes_punt_is_on_the_palette`, and `test_the_shipped_scribes_punt_is_fresh` in `tools/art/test_tilegen.py`.
- Mutation checks: the old room, no `deck:` header, no move for the scroll, no move for the chest, a lamp that clears no fog, and a gunwale two rows low each fail the first test.

The result of the local suite is in the pull request.

## Bible

New 12.246; 3.3 counts the room among those as large as the view.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Marsh Road shows what its tablet says; the Heart Stair and the Drowned Market are next. |
| Art cohesion | 15 | 98 | A drawn landmark in the Haar; its walls are still scattered tiles. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. The Sky Steps still sit at their frame budget. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Heart Stair (`evercrown/heart_stair`): seven alike shelves; vary length, thickness and slope, and break two.
- The Drowned Market (`vorrhallow/drowned_market`): a flat corridor; 60x34 or larger round one lit landmark.
- A wood drawing each for the Haar's and the Heartwood's walls, as the Boughs have (12.243).
- The hero's raised shield, a flat orange rectangle: side on, a rim, a boss, metal values, his hand behind it.
- The Everbloom avatar's base, for Sean's approval.
