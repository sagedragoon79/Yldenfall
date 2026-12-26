# Pass 801: the ceilings are not ruled lines

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defect of six
grades running: rooms are boxes cut from tile, with long flat floors and ceilings.

## Fix

- **Pieces of the wall hang below every flat roof** (`BrokenSoffit`), two to seven tiles wide, uneven, overlapping the tile's edge,
  with rubble or root in the corners. Laid stone and plate break block by block along their courses; bark, earth and crystal break
  ragged. Eight zones take it. Hearthroot's kept vaults and the Trials don't.
- **It is dressing.** No collision, under every actor, and its depth follows the headroom: 40 px in a tall hall, 5 in a passage.
  Nothing hangs over a door, water, wind, a foe's perch, a secret or a light.
- **The Smelter is two vaults.** Its roof was 78 tiles at one height. The room is 80x34 now, in the map cells it had, with a high
  vault over the crucible, a pier where the bat hangs, and a lower vault east. Everything played is eleven rows down.
- No PixelLab generations.
- Before and after: `shots/pass-801-ceilings.png`, the old on the left and the new on the right.

## Tests

- `tests/test_broken_soffit.gd`, six tests: large uneven pieces with bare edge between, the headroom rule (a plank is a floor too),
  blocks that end on their courses with no lone splinter, dressing under every actor, the zones that keep their roofs, and the Smelter.
- Mutation checks: no headroom rule, planks ignored, no settling, nothing kept bare, no pieces between the corners, the overlap under
  the ceiling's shade, Hearthroot broken too, the crucible's old short chain, and the chest's old cell each failed.

The result of the full local suite is in the pull request.

## Bible

New 12.223.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Smelter is a hall with two vaults; floors are still long and level. |
| Art cohesion | 15 | 98 | Ceilings break in their zone's own stone; the Storm Ledge's bands and the plaza's towers are still flat. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Two meshes a room, built once at load. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The other half of the boxes: long level floors, and the fill above and below the 23-row rooms (the Vorrhallow kennels, the Thicket
  Road). The kennels and the road want what the Smelter had.
- The Gloamweaver's raised legs merge into one pale fan, and hanging, her abdomen merges with the vault's shadow.
- The Storm Ledge's smooth wavy bands and clutter, and the plaza's rows of towers.
- The hurt hero: a flash of the whole body and a sharper recoil. A small hit.
- The Drowned Warden's foot beside his pillar, and his stamped wave.
