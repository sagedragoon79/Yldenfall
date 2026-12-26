# Pass 802: the kennels and the Thicket Road stand on several floors

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue: the grades' first defect, seven
running, is long flat rooms with level floors and solid fill. Pass 801 broke the ceilings; this is the floors.

## Fix

- **Thane's Kennels, 80x34:** a landing, the hounds' floor three rows down under a high vault, and a terrace four rows up at the throne's
  door. The scroll's loft is a balcony on the great pier. The trestle that led nowhere is gone.
- **The Thicket Road, 60x34:** the road drops to the thorn pit and climbs again, under two hollows with a hanging trunk between them.
  The wind-niche is cut in the trunk, and its gate holds as it did.
- **The crystal halls' glows are uneven:** one crystal burns in any fourteen tiles, at one of three sizes; the rest are embers.
- Old saves keep their five pickups, and a rest at the kennels' shrine wakes on the terrace.
- No PixelLab generations.
- Before and after: `shots/pass-802-floors.png`, the old on the left and the new on the right.

## Tests

- `tests/test_room_floors.gd`, three tests: the rooms' size, map cells, floor levels and longest level runs; what an old save took and
  where it wakes; and the crystals' shares.
- The wind-niche, the pods and the thorn pit are played at their new cells (`test_abilities.gd`, `test_pogo_routes.gd`).
- Mutation checks: no embers, crystals of one size, embers in every zone, a pickup and a rest left out of the moves, and the old road each failed.

The result of the full local suite is in the pull request.

## Bible

New 12.224.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Two more rooms have real height; Polesend and the arenas are still level. |
| Art cohesion | 15 | 98 | The crystal halls have dark between their lights; the plaza's towers and the Storm Ledge's bands are still flat. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Polesend: a level floor, and its people in a line.
- Guardians' arenas that look like ordinary corridors (Thane Vorrund's, the Drowned Warden's).
- The Gloamweaver's raised legs merge into one pale fan, and hanging, her abdomen merges with the vault's shadow.
- The hurt hero: a flash of the whole body and a sharper recoil. A small hit.
- The Storm Ledge's smooth wavy bands, and the plaza's rows of towers.
