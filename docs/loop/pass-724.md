# Pass 724: the Boots' way back over a wall's lip and the climbed ceiling doors are played, and the Spire Stair's step is two cells

Date: 2026-12-13. No new notes from Sean. Top of the queue (Sean, 2026-12-10, after PR 795 made
lab A the game's movement): "walk every zone on the new feel and fix what it breaks". Passes 720
to 723 walked the ordinary rooms' jumps, wall climbs, drops and ability jumps. Two moves were
still open, both of the Climbing Glove with something more, and one room fix from pass 722's
survey. No PixelLab generations or Autosprite credits were spent.

## Audit

A wall gives one jump, thrown away from it. The reach checker (`Reach._climb`) adds two moves on
top of that:

- **The lip.** With the Featherstep Boots the second jump carries the hero back over the lip of
  the wall he jumped from: up to five rows over the catch (`Reach.BOOT_WALL_RISE`), one or two
  columns in. From a catch four rows over the floor that is a lone wall of nine.
- **The climbed ceiling door.** A catch or a wall jump that puts the feet within three rows of
  the room's top, under a ceiling door, goes through it.

A scripted hero played, in its real room with the real controller, every ledge the checker
reaches over a lip that no lesser kit's checker joins inside the room (nothing, the Glove alone,
the Boots alone), and every ceiling door the checker gives a floor by a climb and not by a plain
jump. He climbs as in pass 721, then presses the second jump for real and steers back over the
lip, or rises into the door until his body touches it, as `World` asks. Wind, wrong gravity,
pods, ladders, veils, water and time-locked water are left out, as before, and so are the
guardians' arenas.

- **The survey: four lips and one door in five rooms.** The Windloft's west shelf, the Fungus
  Shaft's top ledge (after eight walls of its flue), the Slag Heap's east block, the Upper
  Stair's slab, and the Lantern Grotto's chimney into the Grub Warren. All are made in two ways
  or more.
- **The envelope holds to its edge.** A lone wall of eight and of nine is climbed over its lip
  under open sky; the checker takes no wall of ten, and a wall of eight is past every lesser
  kit. A flue three columns wide, five, and one (a chimney) is climbed into the door at its top.
- **Under a roof on the head the second jump is pressed late.** With a roof resting on the
  head of a hero stood on the wall's top, a second jump at the top of the wall jump strikes the
  roof out from the wall and falls short of the lip, however the wall jump is timed. Pressed as
  he falls back to the wall (160 to 240 px/s down) it carries his feet over, on every route.
  The Fungus Shaft and the Upper Stair have that roof and are made, so the checker's claim
  stands and the bot learned the late jump. (A first cut of this pass tightened the checker to
  ask a clear row over the head; it dropped those two real ledges, which are made, so it was
  taken back out.)
- **The Spire Stair (pass 722's survey).** The plank under the conduit floor stood four cells
  from the plank east of it, a row down, under a roof at the head: the same shape as the Sapwell
  Deeps' chest shelf. The checker jumps it; the real jump has nowhere to rise and a run off the
  edge clears two cells. Only the long way round joined the two.

## What changed

Design bible 6.16; `levels/README.md`; `levels/spires/spire_stair.room`; no code but tests.

- **The Spire Stair:** the lower plank is seven tiles long (columns 25 to 31), two cells from
  the upper. Looked at in a screenshot: the two read as one stair.
- **The rule (levels/README.md):** a wall for the Glove and the Boots together is nine rows at
  most; a lip under a roof on the head works by a late second jump, but give it a row of air
  where you can.
- **The walk runs on every test run** and finds new rooms by itself.

## Tests

New `tests/test_room_lip_climbs.gd`:

- `test_every_lip_and_climbed_ceiling_door_in_the_ordinary_rooms_is_made` plays the four lips
  and the door: none lost, none made in fewer than two ways, and the walk no smaller.
- `test_the_lip_of_a_lone_wall_is_made_to_its_edge` plays walls of eight and nine, and asks the
  checker for no wall of ten and no wall of eight with a lesser kit.
- `test_the_lip_is_made_under_a_roof_by_a_late_second_jump` plays both walls under a roof on
  the head and one and two rows over it, and asks that under the roof on the head the early
  second jump is lost three times of three and the late one made three of three.
- `test_a_ceiling_door_over_a_flue_is_climbed_into` plays flues three, five and one wide.

In `tests/test_room_drops.gd`, `test_the_spire_stairs_step_under_its_roof_is_run_off` plays the
step in the room as it is (made in two ways or more) and as it stood (lost every way).

Mutation checks: with the late second jumps taken out of the bot, the roof test fails (the walls
under a roof on the head are lost); with the Spire Stair's plank put back, its test loses the step.

Full suite on this PC: 44,629 checks passed and 0 failed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Every lip and climbed ceiling door is played; the Spire Stair's step is a step. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

Sean's first item is walked: every zone, every arena, and every kind of move the checker takes
in the ordinary rooms. His second item goes round again from the first guardian with what each
pass left open (pass 719's list stands), the Haar Wyrm first. Pass 725 is the next independent
grade. The marsh road's rain and fog overlay is the grade's first art defect. A body in the west
wall still shows through the Root Chamber's west door. The workbench's roost-tell picture crops
Skyrend at the frame's bottom edge.
