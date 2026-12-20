# Pass 764: the Storm Ledge fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases. The third is the pass 760 grade's second defect,
"the camera is too far out ... a third to half of each frame is solid tile or black void".
Pass 762 found the cause (rooms built one old screen, 44% of the frame), added `screens:` so a
room can grow in its map cell, and rebuilt Market Row. Its "Next" named `spires/storm_ledge`
first: "an open ledge that the fill turns into a cave".

## Audit

Took `spires/storm_ledge` as the game frames it (`shot.tscn`). The 40x23 room sat in the middle
of the frame with dark stone on every side, about 30% of the picture on the left and right and
a band over the top. The island's overhang (12.76) read as a cave's roof; the storm's skyline,
its islands and its lightning showed only in a strip between roof and floor.

Thirteen test files name the room: its overhang (`test_storm_ledge.gd`, `test_ceiling_forms.gd`),
its haunches, patches, tiers and specks, its pogo run, its backdrop shift and its rain.

## Fix

- The room is 60x34 with `screens: 1, 1`, at 49, -10 as before.
- The ground is the old ground, moved: floor, thorn pit (seven bulbs), the chest's crag and both
  doors are eleven rows down and nine columns east, shape for shape, so every jump the tests
  play is the jump it was. The west floor and the east ledge are longer.
- The eleven rows went to the sky. The overhang is 12.76's drawn larger: west hollow, a mass and
  spur, the great vault open to the top row over ten columns, a second mass and spur, an east
  hollow. `tools/levels/haunches.py` laid 39 haunches. Twelve rows of open storm run wall to
  wall under the spurs.
- The chest moved with its crag (26, 15 to 35, 26): `GameState.MOVED_PICKUPS` has the move.
  The pogo run in `tests/test_pogo_routes.gd` and the chest in `tests/test_storm_ledge.gd`
  name the new cells. Nothing found or fought changed.

Looked at 1x beside the frame from before. The skyline, three adrift islands and the lightning
fill the frame, and the rock frames them; no fill is in the picture. Seen and left: the masses'
flanks fall two rows a column, so they step where the old ones sloped; the spurs are one tile
wide and look thin at this size; the three hollows read a little like arches in a row; the
lower half of the room is quiet air.

## Test

- `test_the_storm_ledge_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 11
  checks): one view, one map cell where it was, over neither neighbour and joined to both; the
  camera's frame inside the room; doors west and east; ten open rows or more wall to wall
  between the island and the crag; the pit and the crag the shapes they were; the chest's move
  listed; the bible.
- Mutation check: with `screens: 1, 1` taken out of the room, three checks fail ("still one
  cell of the map", "covers neither neighbour", "still joins both").
- The room's older tests pass unchanged but for the two constants (the chest's cell, the pogo
  run's cells).

## Bible

New section 12.189; 3.3 counts 16 rooms sixty tiles wide and names the Storm Ledge; 12.1 and
12.76 point at it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Two rooms fill the view; 56 single screens are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more single screens at 60x34, one or two a pass: the amber falls, the source hall;
  then Hearthroot's gates and the rest of the Spires' single screens.
- The pass 760 grade's fifth defect: the core's beam, a tell on the guardian itself, a larger
  hit in the Kettleforge.
- Still open: the crystal spikes' marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms
  room budget (pass 746); the 13th palette ramp, waiting on Sean (pass 740).
- An independent grade is due at pass 765 (the last was pass 760).
