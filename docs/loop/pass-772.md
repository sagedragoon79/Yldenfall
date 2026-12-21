# Pass 772: the Fallen Bridge fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. The third
is the pass 760 grade's second defect, "the camera is too far out ... a third to half of each
frame is solid tile or black void". Pass 771's "Next" named the Spires' rooms.

## Audit

Took `spires/fallen_bridge` as the game frames it (`shot.tscn`). The room was 60x23: as wide
as the view and a third shorter, so a slab of brick lay over it and another under it, 32% of
the frame. The sign says the storm took the bridge's middle, and the storm was a strip
sixteen rows deep.

It is the first of the rooms built sixty wide to be rebuilt. It takes two map cells, so made
taller with no `screens:` line it would take four and cover the cells under it. It holds no
pickup and no rest. Read by cell elsewhere: `test_keel_the_fallen_bridge_hangs_every_floating_stone`
(columns only), and the workbench's Spires hit frame, which finds the Thunder Beetle by its
letter.

## Fix

- The room is 60x34 with `screens: 2, 1`, at 52, -11 as before.
- What is played is the old room, cell for cell, eleven rows down: both piers, the four
  spans, the footing, the thorn bulbs, the three foes and both doors. The sign moved with its
  pier (4, 12 to 4, 23).
- The eleven new rows are sky under what is left of the bridge's arch: a west springer (a
  haunch a column from row 14 to row 6, a crown three rows deep to column 22, broken off), an
  east stub (seven columns of haunch, a sheer break) and three stones of the arch afloat
  between them, each lower than the last. `StoneKeel` hangs a keel under each by itself.

Tried first with two springers of a size, each a straight diagonal: the frame read as a tent,
a cave mouth with two stones in it. The second take is lopsided, with a long west crown and
a short east stub, and a third stone; the stones now trace the lost arch from one to the
other. Looked at 1x beside the frame from before. No fill is in the picture, and the
backdrop's islands and spires stand in two thirds of it. Seen and left: the roof's top row
is a strip of brick from wall to wall, so the whole still reads as a vault as much as a
broken arch; the springers are masses to the roof and not thin ribs; the floating stones
wear the floor's moss and a candle; the west crown's underside is flat for seven columns.

## Test

- `test_the_fallen_bridge_fills_the_view_and_keeps_its_map_cells` (`tests/test_rooms.gd`, 16
  checks): the size; two map cells where they were, touching the Broken Shrine and Carillon;
  the camera's frame inside the room; both doors walked through; the sign; the played rows
  row for row; air and stone in the new rows; the west springer and its broken crown; the
  east stub; the three stones; the open storm under them; a keel under each floating stone;
  the bible.
- Mutation checks: with `screens: 2, 1` taken out, one check fails (the room takes 2x2
  cells); with the middle stone taken out, one fails (two stones).
- `test_keel_the_fallen_bridge_hangs_every_floating_stone` passes unchanged, and
  `test_every_room_keeps_the_bibles_size` keeps 3.3's count at 22.
- The full local run and CI (test and mix) ran side by side on this pass; their results are
  in the pull request and in the workbench's done entry.

## Bible

New section 12.197; 3.3 says the Fallen Bridge is as tall as the view; 12.1 lists it among
the rebuilt rooms.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Ten rooms fill the view, and the bridge has its arch; 51 single screens and the other rooms 23 tiles tall are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the Spires' single screens (the
  Broken Shrine needs a `MOVED_RESTS` entry and its chest a `MOVED_PICKUPS` one; Spire Foot),
  then the rooms the pass 770 grade named (the Bell Loft, the Windloft, the Drowned Market,
  the Veins, the Tower's rooms).
- A room's top row is always brick: let a room open its roof to the sky (a `sky:` span in
  the header, or a tile the ring test allows), so the Spires' rooms stop reading as vaults.
- Furnish the King's Hall (a throne on the dais, a long table or hearth in the west bay) and
  build something in the plaza's hall.
- The pass 770 grade's new defects: water and falls, banded light shafts, hut variants, the
  minimap's slab.
- The pass 765 grade's first defect: terrain tiles. Its second: a rim on every actor.
- The flaky guardian-tell check (`test_every_guardian_tell_is_heard_as_it_starts`).
- Still open: the core's beam and the Kettleforge hit (pass 760 grade); the crystal spikes'
  marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms room budget (pass 746); the 13th
  palette ramp, waiting on Sean (pass 740).
