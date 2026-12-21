# Pass 770: the King's Hall fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. The third
is the pass 760 grade's second defect, "the camera is too far out ... a third to half of each
frame is solid tile or black void". Pass 769's "Next" named the King's Hall.

## Audit

Took `hearthroot/king_hall` as the game frames it (`shot.tscn`). The hall was one old screen,
40x23: a lit box in a wall of dark brick, 44% of the frame. Two piers a tile wide hung eight
rows from its ceiling at columns 13 and 21, between the door and the dais, over nothing.

The hall holds the Reeve and an inner door and no pickup. Only its own cells are read by tests:
`tests/test_world.gd` talks to the Reeve wherever he stands, and the atlas names the room.

## Fix

- The room is 60x34 with `screens: 1, 1`, at 1, -1 as before, over the plaza.
- The door is at column 6 as it was, eleven rows down.
- The dais is the old one (a ramp, seven tiles, a ramp), twelve columns east and eleven rows
  down, at columns 39 to 47. The Reeve stands on its middle, at 43, 29.
- The two piers frame the dais: columns 37 and 49, a tile clear of each ramp, from the
  vault's crown to row 20, with ten open rows under them.
- The roof is the gates' shallow vault (crown at row 2, feet at row 9).
- No pickup moved, so `MOVED_PICKUPS` is as it was.

Tried first with everything twenty columns east and the piers where the shift put them
(33 and 41): they stood beside the dais and framed nothing. Looked at 1x beside the frame
from before. The skyline runs wall to wall, the piers stand either side of the Reeve with the
wall candles lit on them, and no fill is in the picture. Seen and left: the floor is flat for
thirty-two columns from the door to the dais; there is no throne, table or hearth; the west
bay is open air to the roof; the walls are bare.

## Test

- `test_the_kings_hall_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 13
  checks): the size; one map cell where it was, over the plaza; the camera's frame inside the
  room; the inner door; the dais a tile over the floor; the Reeve's cell and the door's
  target; fifteen hundred cells of air and no more than a fifteenth brick; the floor row cell
  for cell; the piers and the open hall under them; the vault; the bible.
- Mutation checks: with `screens: 1, 1` taken out of the room, two checks fail; with the
  Reeve moved off the dais's middle and the west pier taken out, two fail.
- `test_every_room_keeps_the_bibles_size` passes with 3.3's count at 21.
- The full run passed 52,314 checks of 52,318. The four misses are three tests on their
  frame-time bounds, in rooms this pass did not touch:
  `test_a_journey_after_the_end_stays_lean` (a second frame at 53.1 ms for 50),
  `test_every_room_loads_and_settles_inside_the_budget` (five rooms loaded in 569 to 661 ms
  for 500, `haar/lampwick` and `tower/smelter` among them; two averaged over 11 ms a frame
  for 8) and `test_every_foes_spoils_rest_in_its_room` (`spires/sky_steps`, 10.43 ms). They
  name a different set each run on this PC (see "stuck" on the workbench, pass 738), so the
  clock is not the build's. CI ran all three on a quiet machine and passed (test in 1h1m28s,
  and mix).

## Bible

New section 12.195; 3.3 counts 21 rooms a screen and a half wide and names the hall; 12.1
lists it among the rebuilt rooms.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Eight rooms fill the view; 52 single screens and the other rooms 23 tiles tall are still windows in the trunk, and the hall's long floor and the plaza's new hall are empty. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the rest of Hearthroot (the
  Ringreader temple, Old Hearthroot), then the Spires' single screens.
- Furnish the King's Hall (a throne on the dais, a long table or hearth in the west bay) and
  build something in the plaza's hall: a gallery or roots from the vault, and lamps low
  enough to light the square.
- The pass 765 grade's first defect: terrain tiles (edge, corner and cap pieces, interiors
  that darken away from the rim). Its second: a rim or lighter band on every actor.
- The flaky guardian-tell check (`test_every_guardian_tell_is_heard_as_it_starts`): seed
  Snapcrown's choices or drive his bite.
- Still open: the core's beam and the Kettleforge hit (pass 760 grade); the crystal spikes'
  marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms room budget (pass 746); the 13th
  palette ramp, waiting on Sean (pass 740).
