# Pass 767: the West Gate fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. The third
is the pass 760 grade's second defect, "the camera is too far out ... a third to half of each
frame is solid tile or black void". Pass 766's "Next" named Hearthroot's gates; the West Gate
is where a new game begins, so its frame is the first picture of the game.

## Audit

Took `hearthroot/west_gate` as the game frames it (`shot.tscn`). The 40x23 room sat in the
middle of the frame, a lit box in a wall of dark brick: fill over it, under it and down both
sides, and the road out a tunnel through the east slab. About half the picture was fill.

The room is the reach checker's start and many tests' first room (`tests/test_boss.gd`,
`tests/test_soak.gd`, `tests/test_systems.gd`). Its cells are in three save tables: the Life
Fruit and the chest in `GameState.MOVED_PICKUPS` (pass 508), its cracked stone and its stone
seal in `GameState.GROWN_GATES`, and both caches in `tests/test_reachability.gd`.

## Fix

- The room is 60x34 with `screens: 1, 1`, at 0, 0 as before.
- The old gate is cell for cell what it was, eleven rows down, column for column: the cache
  behind cracked stone and its Life Fruit, the way in, the tablet, the step, the sealed vault
  and its chest.
- The roof is one shallow vault: a diagonal of eight haunches at each wall, row 9 to a crown at
  row 2 that runs 42 columns.
- The road runs twenty columns longer. Over its last ten stands the gatehouse, ten rows of
  wall with five merlons, and the road leaves under it, four tiles tall; a haunch tapers its
  foot. A fallen block lies on the road before it.
- Saves: `MOVED_PICKUPS` moves the fruit, the chest and each cell of the cracked stone and the
  seal eleven rows down; the two pass 508 moves point at the new cells (the moved-pickup test
  allows no chain); `GROWN_GATES` names the two grown walls at their new cells.

Looked at 1x beside the frame from before. The skyline runs wall to wall under the lamps and
banners; the gatehouse reads as a wall with a head. Seen and left: the road is flat for
sixteen columns between the sealed vault and the fallen block; the gatehouse's face is bare;
the west wall is bare for seventeen rows over the cache; the fallen block is a plain pyramid.

One slip, mended: after the mutation check a `git checkout` of the room file put back the
committed 40x23 room, since the new one was not committed yet. It was rebuilt by the same
script and matches what was screenshotted; the test's cell checks hold it.

## Test

- `test_the_west_gate_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 15
  checks): the size; one map cell where it was, beside the plaza; the camera's frame inside the
  room; the door east; the way in on its old spot; twelve hundred cells of air and no more than
  a seventh brick; the old gate's five rows; the ten moves; a save older than pass 508 brought
  all the way over; the gatehouse, the road and the vault; the bible.
- Mutation check: with `screens: 1, 1` taken out of the room, two checks fail.
- `test_a_moved_pickup_stays_taken` (`tests/test_systems.gd`) now reads cracked stone and
  stone seals as cells that keep an id, and passes over all 73 checks.
- `tests/test_reachability.gd`: the two caches' cells are the new ones.
- The full run passed 52,261 checks of 52,263. The two misses are one test,
  `test_every_room_loads_and_settles_inside_the_budget`, on `evercrown/proving_scar` (505 ms
  for 500, 8.22 ms for 8), a room this pass did not touch. Run alone it missed again, on other
  rooms each time, and it missed on `origin/main` too (thirteen rooms, the gym at 10 s):
  another game was running on the PC through the run, so the clock was not the build's. CI
  runs the same test on a quiet machine.

## Bible

New section 12.192; 3.3 counts 19 rooms sixty tiles wide and names the West Gate; 12.1 lists
it among the rebuilt rooms.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Five rooms fill the view, the first frame of the game among them; 54 single screens and the other forty-wide rooms are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the East Gate, then the rest of
  Hearthroot and the Spires' single screens.
- The pass 765 grade's first defect: terrain tiles (edge, corner and cap pieces, interiors
  that darken away from the rim). Its second: a rim or lighter band on every actor.
- The flaky guardian-tell check (`test_every_guardian_tell_is_heard_as_it_starts`): seed
  Snapcrown's choices or drive his bite.
- Still open: the core's beam and the Kettleforge hit (pass 760 grade); the crystal spikes'
  marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms room budget (pass 746); the 13th
  palette ramp, waiting on Sean (pass 740).
