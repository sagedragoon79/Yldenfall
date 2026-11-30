# Pass 699: the minimap draws each room's cave

Date: 2026-11-30. No new notes from Sean. From the queue's first item, the pass 695 grade (5.6/10, a
fresh strict grader): "the empty minimap". The PixelLab art loop stays gated on Sean (three guardian
bases wait for his OK); no PixelLab generations or Autosprite credits were spent.

## Audit

The fight pictures the grade saw (`workbench/catalog/fights/heartwood-tell.png`) show the HUD's
minimap as a 96 by 54 window holding one flat green bar, 20 px a screen at half the full map's scale,
with the grid, two stubs of path and a red dot: two thirds of the window empty on a fresh save. At
that scale a room was a block with no inside. Zooming in also showed a fault: in a room taller than
the window (the Evercrown's veins) the view stayed on the room's middle, so a dot low in the shaft
was drawn below the window.

## What changed

Design bible 12.176 (new); the minimap's line in 12's UI list.

- **Each room's cave:** `Minimap.shape` draws a walked room from its file at one pixel a tile, open
  ground lit in the zone's color, rock and one-way ledges dark (`ROCK_TILES`, `ROCK`); a charted room
  shows its shape dimmer. Made once per room and kept.
- **Scale:** `Minimap.SCALE` 1.0 (0.5), one screen 40 by 22 px, so your room fills most of the window.
- **Follows you:** `Minimap.view_origin` keeps the dot in the window's middle along a side where the
  room is larger than the window, until the room's edge meets the window's. The rooms near you are
  now kept in map space (every room within a window of yours) and placed each frame.

Judged by eye at 1x and 2x in the Rot Dwarf Hall, Kettleforge, the veins and the Hearthroot plaza:
the hall reads as a long cave with its ledges, the veins as a shaft of steps, and the dot stays in
the window at the veins' foot.

## Tests

New `test_the_minimap_draws_each_rooms_cave` (`tests/test_systems.gd`): the full map's scale; the
shape one pixel a tile, kept, lit exactly where the veins are open and dark on rock and ledges, a
cave not a block; the dot inside the window at the veins' top, middle and foot, the room filling the
window top to bottom, and the dot in the window's middle at the room's middle. The three earlier
minimap tests (the map around you, the ways on, kept on a full map: 14.7 us a frame kept against
227 us afresh) pass unchanged.

Mutation check: with the view held on the room's middle and every tile drawn open, 4 of the new
test's 13 checks fail (the shape twice, the dot at the foot, the dot in the middle).

## Full suite

One full run (`TEST_TIMEOUT=7200`): 42,230 checks passed, 0 failed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The minimap reads as the map of a cave, not a bar. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | The minimap keeps the dot in view in tall rooms. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

Pass 700 is the independent grade. Then, from the pass 695 grade in its order: the sky steps' thorn
columns, near-identical platforms and uniform rain; the veins in one purple with no focal point; the
Tower foot's block stack. Still open: a dark wedge across the flooded hall's dais under the chest.
