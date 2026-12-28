# Pass 826: the Root Shrine stands in its cradle

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grades of passes 822 to 825 name the
Root Shrine's dead margins and a shrine that doesn't command its room.

## Audit

| What | Before |
| --- | --- |
| Frame | 40x23 tiles in a view of 60x34: over half the picture was wall |
| Roof and floor | one ruled line each, with one bump |
| Landmark | none: the shrine was 33 px tall, between two trestles |
| Story | the tablet says "a shrine the roots grew around but never touched"; no root was near it |

## Fix

- **The room fills the view** (60x34), in the map cell it had (`screens: 1, 1`).
- **The shrine is the landmark**: a standing stone 110 px tall, with a great root that parts over it and never touches it. The stone is the room's Meditation Shrine, and its rune burns brighter when you rest.
- **The vault hangs to a point over the root**, and the floor falls from its knoll by slopes. No trestle is left.
- **What was played is kept**: the Mana Dew (now on a balcony, two jumps up, no ability needed), the tablet, the false root across the way west, and both doors. Old saves keep the Dew and wake at the stone.

Changed by eye: the stone came out paler than its rune, so its greys are a step down; matched against every ramp they turned green, so they are held to the two grey ramps.

Found by the reachability checks and fixed: the jump to the balcony was six columns, and a longer ledge then pinched the way west under it to three tiles.

PixelLab: 25 generations (subscription), one picture, kept at the first try.

Before and after: `shots/pass-826-root-shrine.png`.

## Tests

- New: `test_the_root_shrine_stands_in_its_cradle`, `test_the_root_cradle_is_on_the_palette`, and `test_the_shipped_root_cradle_is_fresh` in `tools/art/test_tilegen.py`.
- Mutation checks: the old room, no move for the rest, no move for the Dew, a rest that doesn't light the rune, and a stone that isn't the shrine each fail the first test.

The result of the local suite is in the pull request.

## Bible

New 12.245; 3.3 counts the room among those as large as the view.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Root Shrine shows what its tablet says; the Drowned Market and the marsh road are next. |
| Art cohesion | 15 | 98 | A drawn landmark in the Heartwood; its walls are still scattered tiles. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The marsh road (`haar/marsh_road`): 60x34 round one lit landmark, with walkable edges and hazards two steps up from the fog.
- The Drowned Market (`vorrhallow/drowned_market`), the same way.
- The hero's raised shield, a flat orange rectangle: side on, a rim, a boss, metal values, his hand behind it.
- A wood drawing for the Heartwood's walls, as the Boughs have (12.243).
- The Everbloom avatar's base, for Sean's approval.
