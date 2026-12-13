# Pass 723: the ordinary rooms' Boots, Stride and water jumps are played on the new movement

Date: 2026-12-13. No new notes from Sean. Top of the queue (Sean, 2026-12-10, after PR 795 made
lab A the game's movement): "walk every zone on the new feel and fix what it breaks". Passes 720
to 722 walked the ordinary rooms' plain jumps, wall climbs and drops. This pass is the last walk:
the jumps the Featherstep Boots, the Elven Stride and water give. No PixelLab generations or
Autosprite credits were spent.

## Audit

The reach checker gives the Boots a taller, longer jump (`Reach.BOOT_JUMP`: seven rows up, seven
columns level), the Stride three columns more on any jump (`Reach.STRIDE_REACH`), and a swimmer
with his head out a jump a little short of the floor's (`Reach.WATER_JUMP`). As with a plain jump,
it asks only that the body's four rows are clear along the landing's row.

A scripted hero played, in its real room with the real controller, every pair of floors that one
of those joins by a single jump and that no lesser kit's checker joins inside the room (nothing
for the Boots or the Stride alone; either alone for the two together). He presses the second jump
near the top of the first, the dash near the top of that, and the jump out of water as he bobs at
the surface, up to six of the checker's routes a pair. Wind, wrong gravity, pods, ladders, veils
and time-locked water are left out, as in passes 720 to 722, and so are the guardians' arenas.

- **The survey: 162 pairs in 36 rooms**: 90 with the Boots, 55 with the Stride, 8 that need
  both, 9 out of water. All are made in two ways or more.
- **Five needed a hero who flies them as a player would**, and the bot learned each: under a
  ledge's lip he stands back in his cell and rises before he steers (Amber Falls, the Mine Vault,
  the Sunken Stair); under a plank he would come up through he taps the second jump late (the
  Drowned Nave, over its spikes); under a roof at the head the second jump comes late and low
  (the Fungus Shaft's pillar).
- **Every envelope holds to its edge on bare ground**: the Boots' (seven up and two across to
  seven level), the Stride's, both together (seven up and five across, ten level), and the
  swimmer's.
- **One claim of the checker's did not hold, and no room leaned on it.** Under a roof in the row
  over the head a jump has no top to dash from. Level, eight columns with the Stride are lost
  there, and nine or ten with the Boots as well; two rows up, eight are made one way only. Seven
  are made, with the Stride or the Boots.

## What changed

Design bible 6.16; `levels/README.md`; `scripts/world/reach.gd`; no room.

- **The checker (`Reach._jump_from`, `LOW_STRIDE_RISE`, `low_stride`, `low_roof`):** where a roof
  stands in the row over the head anywhere over a jump, level or up to two rows up, the Stride
  adds two columns to a plain jump, not three, and nothing to the Boots' jump. The whole map's
  reachability tests pass with it.
- **The rule (levels/README.md):** a gap meant for an ability is played; under a roof at the head
  count seven columns; keep a launch cell clear of the lip it jumps past.
- **The walk runs on every test run** and finds new rooms by itself (about 2.5 minutes).

## Tests

New `tests/test_room_ability_jumps.gd` (35 checks):

- `test_every_ability_jump_in_the_ordinary_rooms_is_made` plays the 162 pairs: none lost, none
  made in fewer than two ways, and the walk no smaller than 145 pairs in 32 rooms.
- `test_the_boots_envelope_is_made_to_its_edge`, `test_the_stride_envelope_is_made_to_its_edge`,
  `test_the_boots_and_the_stride_together_are_made_to_their_edge` and
  `test_the_jump_out_of_water_is_made_to_its_edge` play each envelope's furthest landings in
  rooms of their own.
- `test_a_roof_at_the_head_takes_the_strides_last_column` asks that the checker gives no jump of
  eight columns (nine and ten with the Boots) under a roof at the head, gives it with one more
  row, where it is played and made, and that seven columns are made under the roof.

Mutation check: with the low-roof rule taken out of the checker, that last test fails (4 checks).

Full suite on this PC: 44,606 checks passed and 0 failed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Every ordinary room's ability jumps are played; the checker no longer strides eight columns under a roof at the head. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | The suite is about two and a half minutes longer. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

Sean's first item is walked but for two moves that need the Glove with another ability: the
Boots' way back over the lip of a wall he climbed, and the ceiling doors a climb reaches. His
second item goes round again from the first guardian with what each pass left open (pass 719's
list stands). The Spire Stair's four-cell gap under its roof reads as a jump and is not one: close
it to two cells or open the roof. The marsh road's rain and fog overlay is the grade's first art
defect. A body in the west wall still shows through the Root Chamber's west door. Pass 725 is the
next independent grade.
