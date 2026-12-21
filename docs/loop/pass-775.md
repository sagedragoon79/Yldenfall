# Pass 775: the Bell Loft fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. The third
is the pass 760 grade's second defect, "the camera is too far out ... a third to half of each
frame is solid tile or black void". Pass 774's "Next" named the rooms the pass 770 grade
named, the Bell Loft first.

## Audit

Took `tower/bell_loft` as the game frames it (`shot.tscn`). The room was one old screen,
40x23: a lit box under a flat roof, in brick that filled over half of the frame. It is the
top of Hollin Tower, and nothing in it said so. Its bell (12.56) hangs its headstock from a
ceiling sixteen rows over the floor (`FallenBell.CEILING`), so a taller room needs stone at
that height over the bell.

Read elsewhere, by cell: the chest (3, 19) in a save's `collected`. The secret's flag is by
room. `tests/test_fallen_bell.gd` finds the bell, the tablet and the ceiling by where they
are, not by cell. The room was in `test_a_rooms_floor_is_not_one_flat_line`'s list of rooms
where no bank fits. The atlas's `tools/atlas/reach.json` names the chest by cell; it is a
local file, kept out of the repository, and was updated by hand.

## Fix

- The room is 60x34 with `screens: 1, 1`, at 16, -7 as before.
- What was played is kept: the west ledge, the false wall, the secret's cover, the chest
  and the two planks cell for cell, eleven rows down; the door is four cells of the east
  wall, on the floor.
- The floor is 51 columns (it was 31). The Iron Dwarf stands at column 30, the tablet at 46
  and the bell at 52, six columns apart as before.
- The roof is pitched: six steps a side from a ridge eighteen columns wide to the walls at
  row 7.
- The bell beam: two rows of stone from column 38 to the east wall, sixteen rows over the
  floor. The bell's straps are bolted into it, and the Gear Bat roosts under it at column 44.
- Two more planks carry the old climb on to the beam's top. Nothing new is found there.
- `tools/levels/floor_banks.py` raised a bank two tiles high at columns 32 to 43, so the
  room leaves the list of rooms kept flat (three are left).
- `GameState.MOVED_PICKUPS` carries the chest.

Looked at 1x beside the frame from before. No fill is in the picture, the backdrop's piers,
gallery and great gear stand in all of it, and the beam, the stub and the rope put the bell
under what it hung from. Seen and left: the hanging planks' chains run the whole height to
the roof and read as hoists more than a stair; the beam is a plain slab of floor stone with
no bell frame or wheel on it; the roof's steps are the wall's brick; the tower's top has no
window to the sky.

## Test

- `test_the_bell_loft_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 17
  checks): the size; one map cell where it was; the camera's frame inside the room; the
  door; the chest's move and an old save's chest; the header; the played cells; the door's
  cells and the floor; the new planks; the beam; the bat and the dwarf; the bank; the
  roof's pitch; the open loft; the chest reached and the beam's top the highest footing
  with the Delver's Pick alone; the bible.
- `test_the_bell_loft_has_its_fallen_bell` passes unchanged: the straps are in stone and
  hang below it, and the tablet and the door stand clear.
- Mutation checks: with the chest's move taken out, two checks fail (the entry, and the old
  save's chest); with the highest plank taken out, two fail (the planks, and the highest
  footing).
- The full local run and CI (test and mix) ran side by side on this pass; their results are
  in the pull request and in the workbench's done entry.

## Bible

New section 12.200; 3.3 counts 25 rooms a screen and a half wide and lists the Bell Loft
among those rebuilt; 12.1 lists it too; 12.150 keeps three rooms flat where it kept four.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Thirteen rooms fill the view, the first of them in Hollin Tower, and the Bell Loft has a roof, a beam and a floor that rises; 48 single screens and the other rooms 23 tiles tall are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the rest the pass 770 grade named
  (the Windloft, the Drowned Market, the Veins, the Tower's other rooms, the Crown Lookout
  first as the Bell Loft's neighbour), then the Sky Spring and the Roost (60x29).
- Dress the Bell Loft's beam (a bell frame and wheel, a set piece) and open a louvred window
  in its roof.
- Dress the spire's face at the Spire Foot: a door frame and sill round the conduit gate,
  and copper running up the wall from the conduit (a set piece).
- Draw the rod on the Broken Shrine's stair (a set piece), so the tablet's second page is true.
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
- The independent grade due after this pass is taken in its last step (the last was at pass 770).
