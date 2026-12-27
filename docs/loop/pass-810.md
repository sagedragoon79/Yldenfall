# Pass 810: the plaza's city is painted, its towers and houses lit as solids

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defect the pass 809
grade asked for: backdrops in a flatter style than what stands before them, the plaza's skyline first.

## Audit

| What | Before |
| --- | --- |
| The far city | ten brick walls, each lit by a ruled strip a third of its width, five kinds of flat top |
| The town | one row of fronts with no side, walls running straight down into a black cutout |
| The street below | one flat color, nearly half the layer |

## Fix

- **A building painter** (`tools/art/town.py`): a lit face, a face in shade, a tiled roof with its own slope, stones only where the plaster is off.
- **The far city** is two rows of great towers with streets on arches between them, under a warm sky.
- **The town** is four rows of houses, each darker than the one behind, the lower two sinking into the dark.
- **Smoke lies between the rows** and takes the darks first, so nothing is cut across by a band.
- The old houses' code is gone. No play tile, collision or foe changed. No PixelLab generations.
- Before and after: `shots/pass-810-plaza-city.png`, the old at the top.

## Tests

- `tools/art/test_tilegen.py`, five new: a house is light on its west and dark on its east, the crest is broken, the rows recede, the picture
  is on the palette in clusters, and the shipped pictures are fresh. Three tests of the old houses are rewritten for the new ones.
- `tests/test_town_skyline.gd`: a lit window is told by the panes' gold now, because the old measure also took red roof tiles.
- Mutation checks: one light for both faces, one house repeated on level ground, one ramp for two rows, and a grain of single pixels in the
  light each fail their test, and a stale picture fails the last.

The result of the full local suite is in the pull request.

## Bible

New 12.232. 12.94 points to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The town's backdrop matches its foreground; the Heartwood's and the Wellspring's do not yet. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Pictures only; nothing per frame. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Heartwood's plain arcs, then the Wellspring's flat rectangles (`crag.py`).
- Skyrend's wings: one wide mass, feathers overlapping at the shoulder, and the ropes out of his flight lane.
- Rooms staged as a corridor between straight bands: Polesend, the Drowned Market, Sylvarre.
- The Warden cut off at the waist beside an island.
