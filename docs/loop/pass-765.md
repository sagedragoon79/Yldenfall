# Pass 765: Amber Falls fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases. The third is the pass 760 grade's second defect,
"the camera is too far out ... a third to half of each frame is solid tile or black void (the
amber falls' sides ...)". Pass 764's "Next" named the amber falls first.

## Audit

Took `heartwood/amber_falls` as the game frames it (`shot.tscn`), at the top and at the floor.
The room is 40x45: one old screen wide, two tall. It is the first of these rooms taller than
the view, so the camera travels up and down it and the fill stood down both sides the whole
way: dark trunk over the left sixth and the right sixth of every frame, the doors showing as
tunnels through it.

Four test files name the room: its Life Fruit (`AMBER_SECRETS` in `tests/test_reachability.gd`),
its tablet (`tests/test_rooms.gd`), and the room-wide walks.

## Fix

- The room is 60x45 with `screens: 1, 2`, at 10, 0 as before. The height is the old height, so
  all four doors keep their rows and open on the same neighbours.
- The hall is the old hall moved ten columns east, cell for cell: the falls and their basin,
  the seven hangers, the Life Fruit's alcove, the low floor and its pocket.
- The twenty new columns are air. West: the Fungus Shaft's ledge is ten tiles longer with a
  brace of root (nine haunches) from under it down into the wall, and the passage to the Glove
  Shrine is ten tiles longer. East: the three-wide chimney is a bay thirteen wide with a
  haunched mass in its top corner; both east ledges are ten tiles longer, the upper one with a
  brace under it. Under the lower ledge the new columns are ground, so the pocket is the shape
  it was.
- The Life Fruit moved with its alcove (31, 13 to 41, 13): `GameState.MOVED_PICKUPS` has the
  move, and `AMBER_SECRETS` names the new cell. The tablets moved ten columns (13, 42 and
  28, 36). Nothing found or fought changed.

Looked at 1x beside the frames from before. The backdrop's roots and trunks run edge to edge
and no fill is in the picture; the braces read as roots holding the ledges. Seen and left: the
braces are ruler-straight 45-degree lines; the west wall under the brace is one bare tile wide
for twenty rows; the east bay is quiet air.

A slip in this pass: the mutation check's clean-up (`git checkout` of the room) threw away the
uncommitted rebuild. The room is built by a script, so it was run again and the result is the
same file; the room was staged before anything else touched it.

## Test

- `test_amber_falls_fills_the_view_and_keeps_its_map_cells` (`tests/test_rooms.gd`, 14 checks):
  the size; two map cells where they were, over none of the four neighbours and touching each;
  the camera's frame inside the room and no fill beside it; two doors west and two east; the
  falls, basin and hangers ten columns east; the Life Fruit in its alcove and its move listed;
  each new strip mostly open air; the west brace; the bible.
- Mutation check: with `screens: 1, 2` taken out of the room, two checks fail ("still two
  cells of the map", "covers none of its four neighbours").
- `tests/test_reachability.gd` passes with the one constant changed.
- The first full run lost one check: `test_every_hard_jump_in_the_ordinary_rooms_is_made` could not
  make the hop from the west ledge onto the Fungus Shaft door's sill, under a ceiling mass the
  first draft hung in the top-left corner. The mass is gone and the ceiling there is the old one.

## Bible

New section 12.190; 3.3 counts 17 rooms sixty tiles wide and names Amber Falls.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Three rooms fill the view; 56 single screens and the other forty-wide rooms are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the source hall; then Hearthroot's
  gates and the rest of the Spires' single screens.
- The pass 760 grade's fifth defect: the core's beam, a tell on the guardian itself, a larger
  hit in the Kettleforge.
- Still open: the crystal spikes' marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms
  room budget (pass 746); the 13th palette ramp, waiting on Sean (pass 740).
- The independent grade due at pass 765 is taken after this pass merges.
