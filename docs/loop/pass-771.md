# Pass 771: the Hall of Rings fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. The third
is the pass 760 grade's second defect, "the camera is too far out ... a third to half of each
frame is solid tile or black void". Pass 770's "Next" named the Ringreader temple.

## Audit

Took `hearthroot/ringreader_temple` as the game frames it (`shot.tscn`). The hall was one old
screen, 40x23: a bare lit box in a wall of dark brick, 44% of the frame. Nothing in the Hall
of Rings was a ring.

It is the first rebuilt room a save can rest in. A save keeps its rest and each Ringreader's
place in pixels (`save_pos`, `ringreaders`), and the Grain Road arrives 32 px past the stop.
In a taller room the old floor is open air, or stone if something is built there. Read by
cell elsewhere: the trial and boss rush launch options (`game.gd`), the Grain Road soak, and
`test_hearthroot_of_old_hides_behind_the_temple`, which walks from the tablet through the
false wall.

## Fix

- The room is 60x34 with `screens: 1, 1`, at 2, -1 as before, over the plaza.
- Three ring windows hang from the vault, for the three springs the tablet names: eight-sided
  openings in a hanging wall of brick, the outer two eight tiles across, the middle one
  twelve and four rows lower. `bare:` keeps decor off their sills.
- The Ringreader stands under the middle ring on a dais (columns 25 to 34), at 29, 29.
- The door from the plaza is at column 6 as it was, eleven rows down. The hidden chamber is
  the old one at the new east wall (false wall at column 53, door at 56, 31); the tablet is
  at column 50, three tiles before it, as it was.
- `GameState.MOVED_RESTS` (new): a save's rest and its Grain Road stop in a rebuilt room move
  with the floor when the save is read. Here, 7 columns east and 10 rows down, from the old
  Ringreader's feet to the new one's. A moved save is not moved again.
- `--trial` and `--rush` begin at the new dais.

Tried first with the rings open to the roof (windows from row 2): they read as three hanging
troughs, their tops lost in the ceiling. A header two rows deep closes them. Tried with a
haunch under each sill: they read as stubs, and came out. Looked at 1x beside the frame from
before. The skyline runs wall to wall and shows through the rings, the Ringreader stands
under the middle one with a banner over him, and no fill is in the picture. Seen and left:
the rings' upper corners are stepped (the haunch tile) and their lower corners smooth; the
floor is bare either side of the dais; the walls are bare. Old Hearthroot stays one old
screen on purpose (the NES filter frames it at 640x360).

## Test

- `test_the_hall_of_rings_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 18
  checks): the size; one map cell where it was, over the plaza; the camera's frame inside the
  room; both inner doors; the dais; the Ringreader at the cell the old rest moves to; an old
  save's rest and stop moved, another town's stop left, a second read moving nothing; the
  Grain Road's arrival standing on the dais; the header; air and brick; the floor, chamber
  and rings row for row; the open hall; the bible.
- Mutation checks: with the rest's move switched off, two checks fail (the save stays at 360,
  320, and the arrival hangs in the air); with `screens: 1, 1` taken out and the middle ring's
  sill opened, three fail.
- `test_hearthroot_of_old_hides_behind_the_temple` walks the new cells, and the Grain Road
  soak meets the Ringreader at his new place. `test_every_room_keeps_the_bibles_size` passes
  with 3.3's count at 22.
- The full local run and CI (test and mix) ran side by side on this pass; their results are
  in the pull request and in the workbench's done entry.

## Bible

New section 12.196; 3.3 counts 22 rooms a screen and a half wide and names the hall; 12.1
lists it among the rebuilt rooms. `levels/README.md` has the rule for rests.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Nine rooms fill the view, and the temple has a shape of its own; 51 single screens and the other rooms 23 tiles tall are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | A save's rest follows a rebuilt room's floor. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the Spires' single screens, then
  the rooms the pass 770 grade named (the Bell Loft, the Windloft, the Drowned Market, the
  Veins, the Tower's rooms). A room with a shrine needs a `MOVED_RESTS` entry.
- Furnish the King's Hall (a throne on the dais, a long table or hearth in the west bay) and
  build something in the plaza's hall.
- The pass 770 grade's new defects: water and falls, banded light shafts, hut variants, the
  minimap's slab.
- The pass 765 grade's first defect: terrain tiles. Its second: a rim on every actor.
- The flaky guardian-tell check (`test_every_guardian_tell_is_heard_as_it_starts`).
- Still open: the core's beam and the Kettleforge hit (pass 760 grade); the crystal spikes'
  marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms room budget (pass 746); the 13th
  palette ramp, waiting on Sean (pass 740).
