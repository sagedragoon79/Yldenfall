# Pass 825: the Threshold hangs round the great bud

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grades of passes 820 to 824 name the
Threshold's even pillars, its near-black mass and the foes lost in it.

## Audit

| What | Before |
| --- | --- |
| Frame | 23 rows tall in a view of 34: a third of the picture was wall |
| Roof and floor | one ruled line each |
| Landmark | none: two alike posts on the floor, two alike posts from the roof |
| Foes | the Shade Knight, dark grey on near-black |

## Fix

- **The room fills the view** (60x34), with `screens: 2, 1` where it was.
- **The great bud is the landmark**: a sealed flower of the Everbloom, 242 px tall, lit from the split between its petals. It beats, and goes dark for good once the Everbloom is cut.
- **Its light falls on the knoll**, so the knight there stands dark on light.
- **The vault is one shape**, and the floor rises and falls by slopes. No pillar is left.
- **What was played is kept**: the helm's pocket, the shrine, the trench's four spikes and the seven foes. Old saves keep the helm and their rest.

Changed by eye: the petals' edges came onto the palette as red, which the zone keeps for what hurts, so they are wine. The haze under the bud was added for the knight.

Found by the first full run and fixed: a bat's loot stuck in the low roof, neither bat hung low enough in the new room to wake (170 px), and the bud's two glows took half
of the room's load to paint (400 ms, now 202).

PixelLab: 25 generations (subscription), one picture, kept at the first try.

Before and after: `shots/pass-825-threshold.png`.

## Tests

- New: `test_the_threshold_hangs_round_the_great_bud`, `test_the_great_bud_goes_dark_with_the_everbloom`, and `test_the_shipped_great_bud_is_fresh` in `tools/art/test_tilegen.py`.
- The first of them holds both bats within waking reach of the ground under them, and the second holds the glow to `SoftGlow`'s falloff.
- Changed: three tests that name the helm's cell or the floor's height.
- Mutation checks: the old room, a rest moved to the wrong column, no move for the helm, a bud with no beat and a bud that never goes dark each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.244; 3.3, 5.2 and 8.9 say what the room is now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Threshold has a landmark, slopes and five heights; the Root Shrine is next. |
| Art cohesion | 15 | 98 | The Evercrown opens on its own flower; its far wall is still ruled diagonals. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Root Shrine (`heartwood/root_shrine`), whose shrine doesn't command the room, then the Drowned Market and the Spire Stair.
- The hero's raised shield, a flat orange rectangle: side on, a rim, a boss, metal values, his hand behind it.
- The Evercrown's far wall: ruled diagonals and flat spikes, painted as the Spires' and the Heartwood's were (12.228, 12.233).
- The Everbloom avatar's base, for Sean's approval.
