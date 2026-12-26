# Pass 805: masonry is not a tile grid

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defect of the
pass 804 grade: masonry reads as a tile grid (the Storm Ledge, the Fallen Bridge, the kennels).

## Fix

- **One large wall drawing for each zone of laid stone** (`tools/art/wallgen.py`): the Spires, Vorrhallow, the Sunken Spring and the
  Tower. Great stones up to 92 px wide, blocks of two courses, small stone between. It repeats after 40 by 24 tiles, not after one.
- **`StoneWall` lays it over the ground tiles**, the fill past the room and a secret's cover. The tiles keep their caps, soffits and faces.
- **Quieter and darker away from the edge**, on a slope between the tiers and not in squares.
- **The corbels of pass 803 are cut from the same stones**, and the haunch's soffit no longer shows behind them.
- **Blind arches** stand here and there, only where a whole one fits. In the drawing itself they were cut into scraps by every ceiling.
- **The floor's shade ends on no line.** It stopped at the room's boundary, which the old noisy tiles hid. It runs on under the fill now
  and eases in from a wall's foot.
- No collision changed. No PixelLab generations.
- Before and after: `shots/pass-805-stone-walls.png`, the old on the left and the new on the right.

## Tests

- `tests/test_stone_wall.gd`, new, six tests: no tile grid in the drawing, the wall on every layer with the edges left alone, no two
  tones at one corner, arches whole, the wall gone where a guardian tears the floor, and no line where the floor's shade ends.
- Changed with the rule: the floor shade's room tests read the shade's own grid, which is larger than the room in these zones.
- Mutation checks: a tone per cell, the cap covered, arches set without checking, no new wall after a tear, and no easing at a wall's
  foot each failed. The old tiles fail the grid measure in all four zones.

The result of the full local suite is in the pull request.

## Bible

New 12.227.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; Polesend and the arenas are still level. |
| Art cohesion | 15 | 98 | Laid stone has large stones of its own; bark and earth still scatter tiles, and backdrops are flat. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | One mesh a layer, built as the room loads; nothing per frame. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- One comb of grey spikes stands in the forest, the marsh and the mine: a hazard of each zone's own, all with one bright tip.
- Skyrend's flight space: purple floating rocks in his hue, and loose cream lines beside his chest and tail.
- The Amber Falls' honey is a hard-edged column.
- Flat backdrops (the plaza's city, the Spires' wavy bands).
- Polesend and Skyrend's roof: large areas with nothing in them.
