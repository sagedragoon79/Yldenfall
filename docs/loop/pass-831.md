# Pass 831: the Evercrown's flesh is one drawing of petals

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grades of passes 828 to 830 all name the Evercrown's walls, "cells of one size over huge masses, a white dot in every other cell".

## Audit

| What | Before |
| --- | --- |
| Wall | one 32 px tile of four round cells, over masses thirty tiles wide |
| Marks | a blue rim on every cell, as bright at the heart of a wall as at its edge |
| Pores | a white dot in every other edge tile, in lines along floors and ceilings |
| Dark | dithered squares over the cells |
| Material | cobbles, in a zone that is the inside of a flower |

## Fix

- **One seamless drawing, 40 by 24 tiles** (`tools/art/fleshgen.py`): petals pressed one on another along a sweep that bends across the wall. Nine are up to twelve tiles long; small ones fill the room between.
- **Quiet inside, lit along the upper edge**, with thin veins from tip to tip, a few wine veins, and five rows of pores in the whole drawing.
- **It is a grown wall** (`StoneWall.GROWN`), so the dark falls by petals and a soffit's shade ends on no line, as in the Boughs (12.243).
- **What hangs from a grown ceiling hangs in one shade** (`BrokenSoffit`). It was lit or not column by column, which showed as stripes on a quiet drawing. The Boughs gain from this too.
- **Fewer pores on the edge tiles** (`MEAT_EDGE_PORE`).

Changed by eye: the first drawing had round folds and read as rubble. Its pores stood in twos and read as eyes, and the crystals in its hollows read as teeth. Small petals filled in as flat blue blobs until their rims were scaled to their size.

PixelLab: none.

Before and after: `shots/pass-831-evercrown-walls.png`.

## Tests

- New: `tests/test_petal_wall.gd` (quieter than the edge and no seam, no two petals of a size, hanging pieces in one shade), and in `tools/art/test_tilegen.py` `test_the_shipped_petal_wall_is_fresh` and `test_few_pores_open_along_the_evercrowns_edges`.
- Mutation checks: the zone not grown, petals of one size, the striped pieces, and the old share of pores each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.250; 12.227 and 12.249 point to it. `docs/art/zone-prompts.json` describes petals.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The flower's inside is grown of petals now; the Heartwood and the Haar still scatter tiles. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Thane Vorrund's leap tell: hunched low, the axe raised clear of his body, a glow that grows along the blade; the pink shards at the hero's feet dimmed.
- The Sky Steps: its platforms gathered into two or three ruined structures, its thorn column in several variants.
- The Heartwood's and the Haar's walls, one large drawing each.
- The Evercrown's ridge: flat spikes that cut the petals' feet in a zigzag.
- The Everbloom avatar's base, for Sean's approval.
