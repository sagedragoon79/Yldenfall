# Pass 774: the Spire Foot fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. The third
is the pass 760 grade's second defect, "the camera is too far out ... a third to half of each
frame is solid tile or black void". Pass 773's "Next" named Spire Foot, the Spires' next
single screen.

## Audit

Took `spires/spire_foot` as the game frames it (`shot.tscn`). The room was one old screen,
40x23: a lit box in a wall of brick that filled over half of the frame, under a flat roof.
The bible calls it the old lift-house (3.3, pass 58), and its tablet says the elves rode the
lightning up from here. Nothing in the room rose.

It is the first rebuilt room with a spell gate, and its cracked stone is one that pass 508
grew by a cell. Read elsewhere, by cell: the gate's tablet in
`test_every_world_change_rewrites_its_sign`'s list (`tests/test_rooms.gd`, 30, 19), the
scroll in `tests/test_reachability.gd` (16, 19), and `GameState.GROWN_GATES` (8, 16 from
8, 17). `tests/test_world.gd` finds the scroll, the conduit and the gate by type and group.
The atlas's `tools/atlas/reach.json` names the two finds by cell; it is a local file, kept
out of the repository, and was updated by hand.

## Fix

- The room is 60x34 with `screens: 1, 1`, at 56, -11 as before.
- What was played is kept: the west door, its ledge and tablet, the cracked stone and the
  Grain Shard, the plank, the scroll and the Hornet cell for cell, eleven rows down; the
  conduit gate, the room behind it and the east door eleven rows down and twenty columns east.
- The floor from the ledge to the gate is 44 columns (it was 24). The Spire Sentinel stands
  at column 30, the conduit at 46, and the gate's tablet at 50, three short of the gate as
  before.
- The spire is the east wall: its face runs from the floor to the roof at column 53 and
  flares into the roof in four steps. The room behind the gate is twelve rows tall. A lamp
  post burns before the conduit and another behind the gate.
- Three stones float in a stair that climbs east toward the spire, the middle one the
  largest. `StoneKeel` hangs a keel under each by itself. The reach checker, given every
  ability, stands on the floor, the plank and the ledge only.
- The west roof hangs over the door in three steps and thins to the wall at row 8.
- `GameState.MOVED_PICKUPS` carries the shard, the scroll and the four cells of the cracked
  stone; `GROWN_GATES` names the grown cell at 8, 27.

Looked at 1x beside the frame from before. No fill is in the picture, the backdrop's
islands, skyline and lightning stand in most of it, and the two lamps make the gate the
brightest place in the room. Seen and left: the roof's top row is a strip of brick from wall
to wall; the spire's face is a plain wall with no door frame, sill or copper on it; the
floating stones wear the floor's moss and candles; the floor is one flat run of 44 columns.

A slip in this pass: the first reach check named the Stride "dash", which the checker does
not know, so it ran without it. Run again with `stride`, the result was the same, and the
test uses the right name.

## Test

- `test_the_spire_foot_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 26
  checks): the size; one map cell where it was; the camera's frame inside the room; both
  doors walked through; the gate's four tiles at column 53 and the conduit at 46; the two
  lamps; the six moved entries; the grown gate; a save from before pass 508 with the wall
  broken has all four cells broken; the tablets; the played cells; the floor; the spire's
  face and the room behind the gate; the flare; the west roof; the three stones; the open
  storm; a keel under each stone; the highest footing with every ability; the bible.
- Mutation checks: with the move of the wall's third cell taken out, two checks fail (that
  entry, and the old save's wall); with the lowest stone brought down beside the ledge, four
  fail (the played cells, two stones, the keels, and the highest footing at row 20).
- The full local run and CI (test and mix) ran side by side on this pass; their results are
  in the pull request and in the workbench's done entry.

## Bible

New section 12.199; 3.3 counts 24 rooms a screen and a half wide and lists the Spire Foot
among those rebuilt; 12.1 lists it too.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Twelve rooms fill the view, and the lift-house has its spire and the stones that climb to it; 49 single screens and the other rooms 23 tiles tall are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the Spire Stair's neighbours are
  done, so the rooms the pass 770 grade named (the Bell Loft, the Windloft, the Drowned
  Market, the Veins, the Tower's rooms), then the Sky Spring and the Roost (60x29).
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
- An independent grade is due after pass 775 (the last was at pass 770).
