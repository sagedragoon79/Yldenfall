# Pass 849: the Marsh Road stands before a drowned wood

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 848 grade names the Marsh Road the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The far layer | grey grain, bare limbs, no light in it |
| The ridge | mounds in contour lines |
| The mid layer | limbs and lanterns on cords |
| The fog | hides 70 to 85% of all three (0.88) |
| The grain | the grades since pass 846 name backdrops coarser than the sprites |

## Fix

- **The ridge is a drowned wood in three planes**: pale dead trees; a sunken chapel, two great bog oaks, one fallen and three graves; a dark bank of reeds.
- **Two huge dead trees stand nearer**, over a second bed of reeds.
- **One pale break lies in the fog**, and on the Marsh Road it is behind the scribe's punt.
- **All three layers are at the canvas's own grain**, the first zone to be.
- **The road's fog is 0.55**, near the towns' 0.6. The rest of the Haar's is as it was.

This is for every room of the Haar that has no town behind it. No layout, timing, reach or damage changed. The road's Lantern Ghost, Drowned Dwarf and Puffcap show a little more through its thinner fog.

Before (left) and after: `shots/pass-849-marsh-road.png`.

## PixelLab

250 generations, all from the subscription (4364 to 4114): ten pictures at 25. Eight are used and two were dropped: a first take in coarse blocks, and a retake that painted its neighbor's layout again. The way that worked, cut-outs on one ground, is in the bible.

## Found on the way

- The chapel's stretch ended in half a far tree. The seam test caught it.
- The oaks' trunks stood at the mud's value. The planes test caught it.
- The art tests ran one by one for several minutes. `--jobs=8` runs them in a little over one.

## Tests

- New: `test_the_haar_stands_before_its_drowned_wood`, `test_the_haars_backdrop_is_at_the_canvass_own_grain`, `test_one_pale_break_lies_in_the_haars_fog`, `test_the_haars_near_trees_leave_the_wood_open`, `test_no_scrap_of_the_hut_grows_with_the_reeds`, `test_the_shipped_haar_backdrops_are_fresh` and `test_the_marsh_roads_break_lies_behind_the_punt`.
- Restated: `test_every_bough_of_a_near_layer_grows_in_from_an_edge` covers the Boughs alone, for the Haar's limbs are gone.
- Mutation checks: one value for every plane, the half tree, 2 px blocks, no break, the hut's shards, no near trees, the zone's fog and the layers slid elsewhere each fail.

The result of the local suite is in the pull request.

## Bible

New 12.272; a pointer from 12.246.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Haar has a place behind it. The Threshold's backdrop is still cruder than its bud. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The struck foe's three tones read as noise: try two tones and its ink outline, in broader masses.
- Backdrops in coarser pixels than the sprites (the Spires, Vorrhallow): repaint them as cut-outs at the canvas's own grain, as here.
- Stair-stepped vaults (the kennels, the Smelter, the Fallen Bridge, the Flooded Hall, the Roost): broken masonry several tiles wide.
- Skyrend's dive: no island behind her lane, brighter talons and landing mark.
- The Threshold's jagged backdrop.
