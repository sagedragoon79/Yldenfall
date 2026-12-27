# Pass 811: the Heartwood's backdrop is painted, its great roots lit as solids

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue: the pass 810 grade asked for the
other backdrops in the hand of the painted city, the Heartwood's plain arcs first.

## Audit

| What | Before |
| --- | --- |
| The far wall | striped fibres in two flat colors, no light on them |
| The ridge | thin arcs in one brown, then a flat dark band over the lower 40 percent of the layer |
| The nearest layer | one-pixel threads and flat, square-topped posts |

## Fix

- **A root painter** (`tools/art/rootwork.py`): a round solid along a curve, lit from the upper left, with bark, knots, moss and a point.
- **The far wall** is two planes of great roots that hang or rise, in green air.
- **The ridge** is four rows of roots in three shapes, each row darker than the one behind it.
- **Softened after the grade.** The independent grade of the first draft (6.4) found the ridge's roots as crisp as the platforms. Their values are
  closer together now and their outlines are gone. The graded pictures show the first draft.
- **The nearest layer** is hanging bunches and four roots that rise from the floor.
- The fibres' and arches' code is gone. No play tile, collision or foe changed. No PixelLab generations.
- Before and after: `shots/pass-811-heartwood-roots.png`, the old at the top.

## Tests

- `tools/art/test_tilegen.py`, five new: a limb is lit from the upper left, it wraps at the seam, the rows part by value, the ridge and the
  nearest layer are on the palette in clusters, and the shipped pictures are fresh. Three tests of the old roots and fibres are rewritten.
- Mutation checks: light with no direction, one shape of root, a blunt tip, no clusters, one ramp for every row, the first draft's ramps, a root the height of the
  layer, and earth filled up to the crest each fail their test.

The result of the full local suite is in the pull request.

## Bible

New 12.233. 12.118, 12.119 and 12.232 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heartwood's backdrop matches its foreground; the Wellspring's and the Roost's do not yet. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Pictures only; nothing per frame. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The amber fall and the Drowned Market's waterfall: irregular edges, a source, a tapering flow, foam or a pool at the foot, light on the stone.
- The Taproot Vault's trunk, a flat cutout before the painted roots (`rootwork.Limb`).
- The Wellspring's flat rectangles and the Roost's hard-edged clouds and rocks (`crag.py`).
- Skyrend's wings: one wide mass, feathers overlapping at the shoulder, and the ropes out of his flight lane.
