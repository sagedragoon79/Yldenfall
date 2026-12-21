# Pass 769: the Fountain Plaza fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. The third
is the pass 760 grade's second defect, "the camera is too far out ... a third to half of each
frame is solid tile or black void". Pass 768's "Next" named the plaza.

## Audit

Took `hearthroot/plaza` as the game frames it (`shot.tscn`), at the west gate and at the
fountain. The plaza was never a single screen: it is two old screens side by side, 80x23, and
the view scrolls along it. But the view is 34 tiles tall, so the room sat in it as a strip: a
band of dark brick five and a half tiles deep over the vault and another under the floor, a
third of every frame, and the far skyline cut off at its roofs by the ceiling.

Many tests stand on the room's cells: the vault (`tests/test_ceiling_forms.gd`), the terraces
and the Three Mouths (`tests/test_spring_wall.gd`), the fountain's sign (`tests/test_rooms.gd`)
and the bloom's start (`tests/test_world.gd`). Its chest had never moved.

## Fix

- The room is 80x34 with `screens: 2, 1`, at 1, 0 as before. Without the header a room 34 tall
  counts as two screens tall on the map.
- The old square is cell for cell what it was, eleven rows down: both terraces and their
  ramps, the court and its posts, the trestle and its chest, both gates, the hall's and the
  temple's doors.
- The vault of pass 663 keeps its rows (crown at row 2, feet at row 8). The eleven new rows
  are open hall between its feet and the square, wall to wall.
- Moved: the chest 26, 13 to 26, 24; the fountain, its headwall and its sign to 40, 30; Old
  Wena to 50, 30; the piper to 22, 28.
- Saves: `MOVED_PICKUPS` moves the chest.

Looked at 1x at the west gate, the fountain and the east gate beside the frames from before.
The skyline's towers stand whole behind the headwall, the lamps and banners hang at the top
edge of the frame, and no band of fill is left over or under the square. Seen and left: the
hall over the square is eleven rows of empty air with nothing built in it; the lamps and
banners hang far over the square and light none of it; the walls are bare for eighteen rows
over the gates.

## Test

- `test_the_fountain_plaza_fills_the_view_and_keeps_its_map_cells` (`tests/test_rooms.gd`, 17
  checks): the size; two map cells where they were, between the West Gate and Market Row; the
  camera's frame inside the room and as tall as it; the four doors; the fountain and headwall
  on the court's floor; nineteen hundred cells of air and no more than a twelfth brick; the
  eleven rows of hall; the vault's crown and feet; the trestle, the terraces and the gates;
  the chest's move and an old save; the bible.
- Mutation checks: with `screens: 2, 1` taken out of the room, one check fails; with the
  chest's move taken out of `MOVED_PICKUPS`, two fail.
- `tests/test_spring_wall.gd`: the terrace test reads the room at 34 rows and its floor at
  row 30. `tests/test_rooms.gd`: the sign test reads the fountain's sign at 40, 30.
  `tests/test_world.gd`: the bloom test starts the hero on the floor's new row.
- The full run passed 52,302 checks of 52,305. The three misses are two tests on their
  frame-time bounds, in rooms this pass did not touch:
  `test_every_room_loads_and_settles_inside_the_budget` (`trials/stillness` loaded in 654 ms
  for 500; `sunken/wellspring` averaged 8.99 ms a frame for 8) and
  `test_every_foes_spoils_rest_in_its_room` (`haar/marsh_road`, 12.72 ms). Run alone straight
  after, the second passed; the first missed again on two other rooms
  (`evercrown/proving_scar`, `heartwood/dwarf_hall`). It names a different set each run on this
  PC (see "stuck" on the workbench, pass 738), so the clock is not the build's. CI ran both
  on a quiet machine and passed (test in 47m13s, and mix).

## Bible

New section 12.194; 3.3 names the plaza's size; 12.1 lists it among the rebuilt rooms.
`levels/README.md` says how a wider room keeps its cells.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Seven rooms fill the view, the town's square among them; 53 single screens and the other rooms 23 tiles tall are still windows in the trunk, and the plaza's new hall is empty air. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- An independent grade is due at pass 770 (the last was pass 765).
- Rebuild more rooms to fill the view, one or two a pass: the rest of Hearthroot (the King's
  Hall, the Ringreader temple, Old Hearthroot), then the Spires' single screens.
- Build something in the plaza's hall: a gallery or roots from the vault, and lamps low
  enough to light the square.
- The pass 765 grade's first defect: terrain tiles (edge, corner and cap pieces, interiors
  that darken away from the rim). Its second: a rim or lighter band on every actor.
- The flaky guardian-tell check (`test_every_guardian_tell_is_heard_as_it_starts`): seed
  Snapcrown's choices or drive his bite.
- Still open: the core's beam and the Kettleforge hit (pass 760 grade); the crystal spikes'
  marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms room budget (pass 746); the 13th
  palette ramp, waiting on Sean (pass 740).
