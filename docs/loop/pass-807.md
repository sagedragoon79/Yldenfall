# Pass 807: one grain for glass, limbs and roots

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defect of the
pass 806 grade: mixed pixel sizes, with the Vorrhallow crystals, the roots and the foreground branches chunkier than the hero.

## Audit

| What | Grain before | Who draws it |
| --- | --- | --- |
| Roots, seams and beds in the deep mass, along the top of a frame | 4 times the hero's | `DeepShade`, when a room loads |
| Vorrhallow's crystals, their seams and crust | 2 times | `tilegen.stillglass_*` |
| Dead limbs in the Haar, the High Boughs and the Spires | 2 times | `tilegen.dead_limb` |
| The low fringe and the hanging frame | the hero's | already right |

## Fix

- **Buried forms are painted pieces** (`tools/art/deepgen.py`), five a zone, stamped by `DeepShade` and faded by its shade.
- **Crystals are cut from their planes**: a prism, a shoulder, a beveled point. The crust no longer covers them as a flat bar.
- **Limbs have bark**: a broken lit side, a ragged flank, knots and stubs.
- Nothing you stand on, fight or read as a tell changed. No PixelLab generations.
- Before and after: `shots/pass-807-one-grain.png`, the old on the left and the new on the right.

## Tests

- `tools/art/test_tilegen.py`, three new: a limb, a growth of glass and every buried piece are at the hero's grain. The first also
  holds the bark, and the last holds each piece whole in its cell and the shipped sheets fresh. The test that pinned a limb to whole
  world pixels is gone, with the rule it held (12.186).
- `tests/test_deep_shade.gd`: a stamp reads its own sheet at the right density, covers a sparse share of the mass, fades out toward the
  lit rock, and never stands beside its twin.
- Mutation checks: coarse pixels fail the limb's and the glass's tests, and the deep sheets' by their freshness check; bark with no light fails the limb's, and forms that do not fade fail the
  room test.

The result of the full local suite is in the pull request.

## Bible

New 12.229. 12.123 and 12.186 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; Polesend and the arenas are still level. |
| Art cohesion | 15 | 98 | Glass, limbs and roots share the hero's grain; the Boughs' leaves and the clouds do not yet. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | One draw for the deep forms in place of thousands of blocks. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Spires' distance: cooler and lighter, half the towers, purple kept for the decks.
- The plaza's city, then the Hornet Gallery's and the Amber Falls' arcs, with `crag.py`.
- The High Boughs' leaves, the clouds and the Evercrown's tendrils are still twice the hero's grain.
- Polesend's far limbs are straight, bare lines.
- One comb of grey spikes stands in the forest, the marsh and the mine.
