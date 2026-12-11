# Pass 705: one turn of the glass carries four footholds

Date: 2026-12-10. No new notes from Sean. Top of the queue (Sean, 2026-12-10, after PR 795 made lab A
the game's movement): "walk every zone on the new feel and fix what it breaks ... Also time the
Stillstone climbs in play (Waterfall Stair, Thane's Stair, Ring of Stillness): a stilled fall's first
foothold is 64 px up against a 68.6 px jump, and the whole climb must fit the 2.5 s freeze." This pass
takes the Stillstone climbs, the part of that check with a number to hold. The rest of the walk (pogo
and pod routes, the boss arenas) stays at the top of the queue. The independent grade that pass 704
named for this pass waits for a pass that changes what the game looks like. No PixelLab generations
or Autosprite credits were spent.

## Audit

A scripted hero climbed every stilled fall in its real room, first frame-perfect, then waiting 0.2 s
after turning the glass and 0.1 s on every foothold. The freeze is 150 frames.

- A hop between footholds (48 px) takes 23 frames on the new jump, and the first hop from a floor
  (64 px, a full held jump) 26. Four footholds and a step off take 101 frames frame-perfect and 131
  with the waits. Five take 124 frame-perfect and do not fit with the waits.
- **Waterfall Stair, upper fall:** five footholds in one go. Frame-perfect only.
- **Thane's Stair, the flight over its niche:** a 16 px hop, five footholds and six tiles across the
  well. Not possible in one turn, even frame-perfect. This is the only way back up from the kennels.
- **Ring of Stillness, first fall:** four footholds, then a fifth jump, because the ledge stood one
  row over the top foothold. 151 frames with the waits.
- **Ring of Stillness, the curtain:** a jump over four tiles, three footholds up, a jump over three
  tiles. About 147 frames with the waits.
- **Ring of Stillness, last fall:** its niche splits it three and four. Fits. Its old note, "a quick
  climber can skip it", is no longer true (seven footholds).
- The Waterfall Stair's lower fall and the Thane's Stair's foot (four each) fit.

The reach checker passed all of these: it knows where a foothold is, not how long the glass lasts.

## What changed

Design bible 3.2 (the Ring of Stillness, Vorrhallow) and 6.16; `levels/README.md`; three rooms.

- **The rule:** one turn of the glass carries four footholds. No stilled climb asks for more between
  dry footings, and a climb ends level with a foothold.
- **Waterfall Stair:** a dry niche (3 x 4) beside the upper fall's third foothold. The climb is three
  footholds, a wait, then two.
- **Thane's Stair:** a second niche (3 x 4) on the west side of the well, level with the third
  foothold over the first niche. Each leg is three footholds.
- **Ring of Stillness:** the first ledge steps down three tiles wide to meet the top foothold, and the
  curtain's far landing is a shelf cut three rows into the far ledge, one foothold lower, with a dry
  step up. Its ring time (32 s) is unchanged: the course has the same two waits.
- The freeze stays 2.5 s and the footholds stay three rows apart, so no fight changes.

## Tests

New `tests/test_stillstone_climbs.gd`:

- `test_every_stilled_climb_fits_one_turn_of_the_glass` plays all ten legs in their real rooms with
  the real controller, waiting 12 frames after the glass and 6 on each foothold. The slowest takes
  131 of 150 frames (the two four-foothold falls); the rest take 65 to 124.
- `test_no_stilled_climb_asks_for_a_fifth_foothold` counts each leg's footholds from the room.

Mutation check: with the three rooms put back as they were, the first test fails on five legs (both
of the Waterfall Stair's upper legs, both of the Thane's Stair's upper legs, and the Ring's first
fall). The second test guards new falls: it fails when a leg added to `LEGS` spans a fifth foothold.

Full suite on this PC: 43,348 checks passed and 2 failed, both timing budgets in rooms this pass did
not touch (`vorrhallow/meteor_rise` loaded in 544 ms against 500; `spires/sky_steps` averaged 8.06 ms
a frame against 8). The PC was busy with other programs (37% load), the rooms named change from run
to run, and unchanged main fails the same load budget (`meteor_rise`, 519 ms) in the same hour. CI's
run is the one that counts for them.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Lab A is the game's movement (PR 795); Sean's by-hand check is under way. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The stilled climbs fit the glass again; pogo and pod routes and the arenas are not walked yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | Dodges timed to the old jump are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

Still Sean's first item: the rest of the walk on the new movement. In order: pogo and pod routes
(every room with a bounce pod or a pogo-only crossing, played with the real controller as the climbs
are here), then one guardian a pass in boss practice (`-- --practice=N`), starting with the Haar Wyrm:
its arena on the new jump and one-wall rule, one attack's tell, its art against the style guide. The
independent grade comes with the next pass that changes a picture.
