# Pass 773: the Broken Shrine fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. The third
is the pass 760 grade's second defect, "the camera is too far out ... a third to half of each
frame is solid tile or black void". Pass 772's "Next" named the Spires' single screens, the
Broken Shrine first.

## Audit

Took `spires/broken_shrine` as the game frames it (`shot.tscn`). The room was one old screen,
40x23: a lit box in a wall of brick that filled over half of the frame. Its tablet says the
roof was torn away by the wind, that the lamps still burn, and that a rod stands on the
stair. The room had a flat roof of brick, no lamp and no stair.

It is the first rebuilt room with a save shrine and with finds. A save keeps its rest in
pixels and each find by room and cell: the Life Fruit (8, 9), the chest (35, 20) and the
Stillglass Shard (32, 20), the last two already moved once by pass 508. Read elsewhere:
`test_spires_state_survives_a_save_round_trip` (`tests/test_rooms.gd`) finds the shrine,
the fruit and the beetle by type, not by cell, and `tests/test_boss.gd` only enters the room.

## Fix

- The room is 60x34 with `screens: 1, 1`, at 51, -11 as before.
- A stair three rows high stands in the middle (columns 24 to 41, a ramp at each end). The
  shrine is on its top at 32, 27 with the tablet beside it, and a lamp post burns on the
  floor either side.
- What was played is kept: the west door, the beetle, the two planks and the Life Fruit cell
  for cell, eleven rows down; the east door, its ledge, the step and the hidden chamber
  eleven rows down and twenty columns east with the wall.
- The roof is torn away: what is left hangs from the west wall (a corbel, then a slab that
  thins from three rows to one and breaks at column 22), the east stub is eight columns, and
  three stones of the roof float over the stair, the middle one lowest. `StoneKeel` hangs a
  keel under each by itself.
- `GameState.MOVED_RESTS` moves an old save's rest onto the stair (12 columns east, 8 rows
  down). `GameState.MOVED_PICKUPS` carries the fruit, the chest and the shard; the pass 508
  entries for this room now name the new cells, so no move is chained.

Tried first with the west slab three rows deep to column 18: it read as a flat ceiling over
a third of the room. The second take thins it in two steps. Looked at 1x beside the frame
from before. No fill is in the picture, the backdrop's islands and skyline stand in most of
it, and the lamps and the shrine make the stair the brightest place in the room. Seen and
left: the roof's top row is a strip of brick from wall to wall; the west slab is a mass and
not a thin roof; the floating stones wear the floor's moss and candles; the rod is not
drawn; the stair's inside shows the deep fill's dark and a patch of brown brick.

A slip in this pass: a `git checkout` meant to undo a mutation also threw away the new test
before it was committed. The test was written again and committed before the next mutation.

## Test

- `test_the_broken_shrine_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 25
  checks): the size; one map cell where it was, touching the Sky Steps and the Fallen
  Bridge; the camera's frame inside the room; both doors walked through; the shrine where
  the old rest moves to; the two lamps; an old save's rest moved, and not moved twice; the
  hero standing on the stair's top there; the five moved finds' entries; the tablets, the
  chamber and the chest's gold; the played rows row for row; air and stone over the planks;
  the west roof; the east stub; the three stones; the open storm; a keel under each stone;
  the bible.
- Mutation checks: with the rest's move taken out, three checks fail (the shrine's place,
  the save stays at 328, 320, and the hero falls from the air); with the middle stone's top
  row taken out, one fails (two stones).
- Run before the full suite, with the new room: the reachability, room jump, drop, climb and
  lip tests, the rain, practice kit and soak tests (171 tests, 6,361 checks, all passing),
  and the ceiling and keel tests. `test_every_room_keeps_the_bibles_size` passes with 3.3's
  count at 23, and `test_a_moved_pickup_stays_taken` with the five entries.
- The full local run and CI (test and mix) ran side by side on this pass; their results are
  in the pull request and in the workbench's done entry.

## Bible

New section 12.198; 3.3 counts 23 rooms a screen and a half wide and lists the Broken
Shrine among those rebuilt; 12.1 lists it too.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Eleven rooms fill the view, and the shrine has its stair, its lamps and its torn roof; 50 single screens and the other rooms 23 tiles tall are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: Spire Foot (the Spires' next
  single screen), then the rooms the pass 770 grade named (the Bell Loft, the Windloft, the
  Drowned Market, the Veins, the Tower's rooms).
- Draw the rod on the shrine's stair (a set piece), so the tablet's second page is true.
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
