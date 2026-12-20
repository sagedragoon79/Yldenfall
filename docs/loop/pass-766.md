# Pass 766: the Source Hall fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases. The third is the pass 760 grade's second defect,
"the camera is too far out ... a third to half of each frame is solid tile or black void (...
the borders of the market, the storm ledge and the source hall)". Pass 765's "Next" named the
source hall first.

## Audit

Took `sunken/source_hall` as the game frames it (`shot.tscn`). The 40x23 room sat in the
middle of the frame: its vault (12.156) read as a hole in a wall of dark brick, with a band of
fill over it as tall as the hall itself and a slab down each side, and both doors showed as
tunnels through the slabs. About half the picture was fill.

Six test files name the room: its vault (`tests/test_ceiling_forms.gd`), its pool's level and
basin (`tests/test_water_held.gd`), its floor shade, its water shafts, its tablet
(`tests/test_rooms.gd`) and the room-wide walks.

## Fix

- The room is 60x34 with `screens: 1, 1`, at 63, -5 as before.
- The vault is the room's roof: it springs from row 13 at both walls and rises eleven steps a
  side to a ten-column crown at row 2. `tools/levels/haunches.py` laid 24 haunches, one on
  every step and at each wall.
- The shore is the old shore, eleven rows down and fourteen columns east, cell for cell: the
  shrine, the way in, the dip, the Shade Knight, the shelf and its Life Fruit. The east shelf
  is six tiles longer.
- The pool is 36 columns wide (it was 22), level with the shore. Its bed climbs to the shore in
  the old three steps; the fallen block is on it, and a broken column's stub stands in the
  middle, two rows under the surface.
- The Life Fruit moved with its shelf (31, 10 to 45, 21): `GameState.MOVED_PICKUPS` has the
  move. The tablet moved with the shore (40, 25). Nothing found or fought changed.

Looked at 1x beside the frame from before. The vault frames the whole picture; the drowned
arcade, the shafts and the falling water fill it, and no fill is in the picture. Seen and left:
the vault's flanks are ruler-straight 45-degree lines for four rows at each wall; the air over
the pool is quiet, with nothing to stand on west of the shore; the east wall is bare for nine
rows over the door.

## Test

- `test_the_source_hall_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 15
  checks): the size; one map cell where it was, over neither neighbour and joined to both; the
  camera's frame inside the room; the doors west and east; a thousand cells of air under the
  vault and no more than a quarter brick; the pool's width and level; the dip; the shrine, the
  way in and the knight; the Life Fruit on its shelf and its move listed; the column and the
  block; the bible.
- Mutation check: with `screens: 1, 1` taken out of the room, three checks fail.
- The room's older tests pass unchanged (`test_the_source_hall_is_one_vault`, the pool's level
  and basin, the floor shade, the shafts); the tablet's cell in `tests/test_rooms.gd` is the
  one constant changed.
- The first full run lost one check of 52,208: `test_every_room_keeps_the_bibles_size` wanted 3.3's
  count of sixty-wide rooms at 18. The bible says 18 now, and that test and the room's tests
  pass on a rerun; nothing else in the run failed.

## Bible

New section 12.191; 3.3 counts 18 rooms sixty tiles wide and names the Source Hall; 12.1 lists it among the rebuilt rooms; 12.142
and 12.156 point at the new rows.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Four rooms fill the view; 55 single screens and the other forty-wide rooms are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: Hearthroot's gates, then the rest of
  the Spires' single screens.
- The pass 765 grade's first defect: terrain tiles (edge, corner and cap pieces, interiors
  that darken away from the rim). Its second: a rim or lighter band on every actor.
- The flaky guardian-tell check (`test_every_guardian_tell_is_heard_as_it_starts`): seed
  Snapcrown's choices or drive his bite.
- Still open: the core's beam and the Kettleforge hit (pass 760 grade); the crystal spikes'
  marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms room budget (pass 746); the 13th
  palette ramp, waiting on Sean (pass 740).
