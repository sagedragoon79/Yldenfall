# Pass 871: the dwarf kings are as fine as what stands before them

**Why this pass.** No note from Sean, here or on the remote workbench. First on the pass 870 grade's list is the Heart's body, which waits for his pick of the core's base. Second: "coarse backdrops behind fine sprites", the dwarf kings behind the throne hall and the Flooded Hall, with a busy backdrop behind the throne hall's fight.

## Audit

| What | Before |
| --- | --- |
| Vorrhallow's ridge and mid layers | half a canvas each, laid in 2 px blocks |
| Lines on the kings | as dark as the play plane's |
| The kings and the pillars behind them | one tone |

## Fix

- **Both layers are painted again at the canvas's own grain**, in seven pictures, over the old layout.
- **Each plane holds its own few tones**, and the planes do not cross. The kings are gray stone, and the pillars behind them blue.
- **The fallen lintel breaks off on a slant**, where it ended in a point.

No layout, foe, tell, damage, or timing changed. Before (left) and after: `shots/pass-871-finer-kings.png`.

## PixelLab

230 generations, 3,345 to 3,115. No credits spent. Seven pictures were kept. Two others were lost: the four pillars, asked for with much empty key round them, came back at half their size, and so did the lintel with its pillars, twice. A picture whose things fill its frame keeps its size.

## Tests

- New in `tools/art/test_tilegen.py`: `test_vorrhallows_backdrop_is_at_the_canvass_own_grain`, `test_vorrhallows_planes_narrow_as_they_recede`, and `test_the_shipped_vorrhallow_backdrops_are_fresh`.
- `test_vorrhallows_glass_comes_to_a_point` now checks both ends of the shards on both pillars.
- Mutation checks: each layer laid in 2 px blocks, a black line on a king, and the lowest shard cut level. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.296. 12.269 points to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Vorrhallow's hall is at the sprites' grain. The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The king's landing figure: a clean outline with a lighter fill, behind the hero (`leap_ghost.py`).
- The Crystal Dwarf's own gray paint in Vorrhallow's light (`FoeLight`).
- The Evercrown's stamens, then the Sunken Spring's and the Storm Spires' ridges, at the canvas's own grain.
- Foes vanish in the Threshold: 12.295's rule on the backdrop behind the walkway.
