# Pass 762: a rebuilt room fills the view and keeps its map cell

**Why this pass.** No new note from Sean. The queue's first item (the guardians) waits on his
OK of the PixelLab bases, and pass 761 did the unattended part of the second. The third is the
pass 760 grade's second defect: "the camera is too far out", the hero about 45 px in a 540 px
frame, "a third to half of each frame solid tile or black void". The item says to check first
how much of that is the workbench's room pictures.

## Audit

- Took `hearthroot/market` and `spires/storm_ledge` as the game frames them (`shot.tscn`, the
  world's own render target). It is the game, not the workbench: the room is a window in the
  middle of the frame, the trunk's fill round it.
- The view is 960x540, Sean's choice of 2026-11-29 (bible 12.1): the 2x art shows one to one at
  1080p, and the hero is a ninth of the frame's height. That stays. Zooming a small room in
  (`World.framing_for`, as the retro room does) would put the art at one and a half screen
  pixels to the texel and bring back the hero size he moved away from.
- The dead mass is the rooms. Of 127 rooms, 58 are one old screen (40x23), 44% of the frame;
  23 more are 80x23 and 19 are 40x45, short one way. 12.1 says "until each zone is rebuilt",
  and `levels/README.md` says to build every rebuilt room at least 60x34.
- None had been rebuilt in three weeks, and the reason is the map. It counts in 40x23 screens
  (`Room.screens_for`, which rounds): a 60x34 room is two cells by two and would lie over its
  neighbours. Rebuilding one room meant laying a zone's map out again.

## Fix

- `screens: w, h` in a room's header says how many map cells it takes (`Room.header_screens`,
  read by `World.build_catalog`); without it the size decides, as before. The map screen places
  doors, shrines, pins and the hero by their fraction of the room, so nothing else changed.
- Market Row is rebuilt at 60x34 with `screens: 1, 1`: a stepped vault like the plaza's, the
  four shops twelve tiles apart (they were seven), the two hung shelves six rows over the
  street as before, two more above them and one above those. Doors west and east at the
  street. Nothing sold, found or fought changed.

Looked at 1x beside the frame from before. The town's far wall and lamps fill the frame; no
fill is in it. One thing seen and fixed on the way: a nine-tile top shelf whose ends lay over
the shelves below was drawn on a trestle standing on two hung shelves; at five tiles it hangs
from the vault like the rest. What I saw and left: the room is a quiet hall with a lot of air
over the shops, and the shelves lead nowhere yet (a double jump's reach, as the old two were).

## Test

- `test_a_rebuilt_room_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 15
  checks): the header's count and its fallbacks; 60x34 covers the view and leaves no fill
  margin in frame; Market Row is one view, one map cell where it was, lies over neither
  neighbour and joins both; the camera's frame is inside the room; the bible and the README say so.
- Mutation check: with `screens: 1, 1` taken out of the room, three checks fail ("still one
  cell of the map", "covers neither neighbour", "still joins both").

## Bible

New section 12.187; 3.3 counts 15 rooms sixty tiles wide and names Market Row; 12.1 points at
the header. `levels/README.md` has the `screens:` line.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | One room fills the view; 57 single screens are still windows in the trunk. Marked down for what the audit found, not for a change. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | The map takes a room's cells from its header. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more single screens at 60x34, one or two a pass, the ones the grades named first:
  `spires/storm_ledge` (an open ledge that the fill turns into a cave), the amber falls, the
  source hall; then the rest of Hearthroot (the gates are 40x23, the plaza 80x23).
- The pass 760 grade's fifth defect: the core's beam, a tell on the guardian itself, a larger
  hit in the Kettleforge.
- The boughs' great leaves (`leaf_shape`).
- Still open: the crystal spikes' marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms
  room budget (pass 746); the 13th palette ramp, waiting on Sean (pass 740).
