# Pass 828: the Heart Stair climbs round a lesser heart

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grade of pass 827 names the Heart Stair
the weakest frame.

## Audit

| What | Before |
| --- | --- |
| Frame | 40 tiles wide in a view of 60: a third of the picture was wall |
| Footings | seven shelves, all 19 tiles by two, at one spacing |
| Landmark | none: the stair is named for a heart, and no heart was there |
| Light | small pores and bulbs only |

## Fix

- **The room fills the view** (60x45), in the two map cells it had (`screens: 1, 2`).
- **A lesser heart is the landmark** (`LesserHeart`, room prop `lesser_heart`): torn muscle with stillglass burning in its wound, 239 px tall, hung from the vault on a braided trunk. It beats with the corrupted foes' glass, and stops once the Everbloom is cut.
- **The climb goes round it**: under the great shelf, up the east side, across in front of the heart, up the west side, and back over its top by a broken crossing.
- **No two footings are alike**, and the great shelf is nearly twice any other.
- **What was played is kept**: all eight foes and both doors. The climb asks for no ability.

Changed by eye: the low way's ceiling corners were laid backwards and drew as teeth, the Iron Dwarf stood with his head in a ledge (moved onto the
great shelf), and the trunk stopped a row short of the vault.

Found by the reachability checks and fixed: the great shelf's face was six rows, with no step (a step now), and a shelf overhead shut the hop to the hung one.
Found by the played jumps and fixed: the hop from the bank to the first step could be made in one way only (the bank is a row higher and its ramp starts further east, clear of the step).

PixelLab: 50 generations (subscription), two pictures. The first, styled on the great bud, came out as a second bud, so only its trunk is used. The retake, with no style picture, is the heart.

Before and after: `shots/pass-828-heart-stair.png`.

## Tests

- New: `test_the_heart_stair_climbs_round_a_lesser_heart`, `test_the_lesser_heart_stops_with_the_everbloom`, and `test_the_shipped_lesser_heart_is_fresh` in `tools/art/test_tilegen.py`.
- Mutation checks: the old room, no middle slab, no Glass Slug, a heart that never stops, and a heart with no beat each fail one of the first two.

The result of the local suite is in the pull request.

## Bible

New 12.247; 3.3 counts the room among those a screen and a half wide, and 8.9 says what the climb is now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Heart Stair shows its heart, and the climb goes round it; the Drowned Market is next. |
| Art cohesion | 15 | 98 | A drawn landmark; the zone's far wall is still ruled diagonals and flat spikes. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. The Sky Steps still sit at their frame budget. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Market (`vorrhallow/drowned_market`): a flat corridor; 60x34 or larger round one lit landmark, and its waterfall (a lip, foam, mist, irregular sides).
- The Evercrown's far wall (`assets/bg/evercrown_*`): ruled diagonals and flat spikes behind every room of the zone.
- A wood drawing each for the Haar's and the Heartwood's walls, as the Boughs have (12.243).
- The hero's raised shield, a flat orange rectangle: side on, a rim, a boss, metal values, his hand behind it.
- The Everbloom avatar's base, for Sean's approval.
