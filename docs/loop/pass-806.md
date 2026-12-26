# Pass 806: the Spires' backdrop is painted

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defect of the
pass 805 grade: backdrops in another, flat style behind textured foregrounds. It asked to start with the Spires.

## Fix

- **A rock painter** (`tools/art/crag.py`): flat split faces, one light from the upper left, three or four values, gathered into clusters.
- **The ridge is three planes** (`tilegen.spire_range`): the ruined city on pale rock, a new middle range of crags, and a dark near range
  with ruins of its own. Cloud lies between them. The striped hill and the flat black row are gone.
- **Towers and bridges are built of blocks**, where they stood before.
- **The islands are at the layer's own grain**, half the block size they had, in the same places and builds.
- **The sky** is in torn bands in place of single-pixel grain, and the Tree's limbs no longer cross into a web.
- No play tile, collision or foe changed. No PixelLab generations.
- Before and after: `shots/pass-806-spires-backdrop.png`, the old on the left and the new on the right.

## Tests

- `tools/art/test_tilegen.py`, five new: no ruled lines in the rock, clusters and three tones in each plane, planes that recede, islands
  at the layer's grain, and the shipped pictures fresh. Three island tests now read the new painter; the old painter and the test of its
  two-pixel grain are gone.
- `tests/test_spires_skyline.gd`: the far plane's tones are counted by its alpha, because the near plane is no longer one flat color.
- Mutation checks: the old ridge fails both rock tests, the old islands fail the grain test, one ramp for two planes fails the depth
  test, noise in the light fails the cluster test, and a stale picture fails the last.
- The art tests draw each ridge once now, so the file runs faster.

The result of the full local suite is in the pull request.

## Bible

New 12.228. 12.98 points to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; Polesend and the arenas are still level. |
| Art cohesion | 15 | 98 | The Spires' backdrop matches its foreground; the plaza's, the Boughs' and the Heartwood's do not yet. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Pictures only; nothing per frame. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The same for the next backdrops: the plaza's city, then the Hornet Gallery's and the Amber Falls' arcs. `crag.py` is ready for them.
- The Vorrhallow crystals and Polesend's branches are chunkier than the hero.
- One comb of grey spikes stands in the forest, the marsh and the mine.
- The Amber Falls' honey is a hard-edged column.
- Polesend and Skyrend's roof: large areas with nothing in them.
