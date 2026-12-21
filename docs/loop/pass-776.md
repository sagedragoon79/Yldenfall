# Pass 776: the Crown Lookout fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. Pass
775's "Next" named the rooms the pass 770 grade named, the Crown Lookout next as the Bell
Loft's neighbour.

## Audit

Took `tower/crown_lookout` as the game frames it (`shot.tscn`). The room was one old screen,
40x23: a lit box in a wall of brick that filled over half of the frame, under a flat roof,
with a Gear Bat roosting either side of a Stillglass Shard high against the east wall, a
climb of three planks up to that shard and the Potion Shard beside it, a Meditation Shrine
and a chest on the floor, a west door to the Bell Loft and a floor shaft south to the
Rafters.

Read elsewhere, by cell: the chest and the two shards in a save's `collected`. The shrine's
rest is read by room and position (`GameState.MOVED_RESTS`). The atlas's
`tools/atlas/reach.json` names the room's finds by cell; it is a local file, kept out of the
repository, and was updated by hand.

## Fix

- The room is 60x34 with `screens: 1, 1`, at 17, -7 as before.
- What was played is kept: the two Gear Bats, the Stillglass Shard, the Potion Shard, the
  three planks, the west door, the shrine and the chest, cell for cell, eleven rows down. No
  column moved: the extra width went in east of the chest, between it and the east wall,
  since every old feature already stood close to the old west and south walls.
- The floor shaft to the Rafters is the same three columns of the south wall, the room's
  bottom edge as before.
- The roof is the Bell Loft's own pitch, copied whole: six steps a side from an 18-wide
  ridge to the walls at row 7, so the two rooms next door to each other read as one cap over
  the tower's crown.
- The floor runs on east of the chest to the east wall, 24 columns where it was 4.
- `GameState.MOVED_PICKUPS` carries the chest and the two shards; `GameState.MOVED_RESTS`
  carries the shrine (and a Ringreader, had one stood here).

Looked at 1x beside the frame from before. No fill is in the picture, the backdrop stands in
all of it, and the shared roof ties the room to the Bell Loft beside it. Seen and left: the
new east floor is bare, with nothing dressed into it; the shaft's mouth at the south wall is
a plain gap in the brick, with no grate or rail; the bats roost over open air with no ledge
or bell-rope near them to say why.

## Test

- `test_the_crown_lookout_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 22
  checks): the size; one map cell where it was; the camera's frame inside the room; the two
  doors' edges; the shrine's move and an old save's rest; the chest's and the two shards'
  move and an old save's `collected`; the tablet; the bats, the shard, the planks and the
  Potion Shard eleven rows down; the west door's four cells; the shrine and chest on the
  floor; the floor's new east run; the floor shaft's three columns; the roof's pitch; the
  bible.
- Mutation checks: with the chest's move taken out of `GameState.MOVED_PICKUPS`, two checks
  fail (the taken state, and the old save's new cell); with one plank's dashes blanked in
  the room file, the planks check fails.
- The full local run and CI (test and mix) ran side by side on this pass; their results are
  in the pull request and in the workbench's done entry.

## Bible

New section 12.201; 3.3 counts 26 rooms a screen and a half wide and lists the Crown Lookout
among those rebuilt; 12.1 lists it too.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Fourteen rooms fill the view, the second of them in Hollin Tower, and the Crown Lookout's roof ties it to the Bell Loft next door; 47 single screens and the other rooms 23 tiles tall are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the rest the pass 770 grade named
  (the Windloft, the Drowned Market, the Veins, the Tower's other rooms), then the Sky
  Spring and the Roost (60x29).
- Dress the Crown Lookout's new east floor and its floor shaft's mouth (a grate or rail), and
  give the Gear Bats a ledge or a bell-rope near their roost to say why they are there.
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
- The independent grade due after this pass is taken in its last step (the last was at pass
  775).
