# Pass 720: the ordinary rooms' hardest jumps are made on the new movement

Date: 2026-12-12. No new notes from Sean. Top of the queue (Sean, 2026-12-10, after PR 795 made
lab A the game's movement): "walk every zone on the new feel and fix what it breaks: jumps that
only the old 72 px arc or a one-wall climb made". Passes 705 to 719 did the Stillstone climbs, the
pogo and pod routes and all thirteen arenas. This pass starts on what was left, the ordinary
rooms, with their plain jumps. No PixelLab generations or Autosprite credits were spent.

## Audit

The reach checker gives a plain jump an envelope in tiles (`Reach.JUMP`: five across up to two
rows of rise, four across at three rows, two across at four) and asks only that the body's four
rows are clear along the landing's row. Two things it cannot know: how much of a 68.6 px rise is
left over a four-row step (4.6 px), and how far a jump carries when a ceiling cuts it short.

A scripted hero with no abilities played, in its real room with the real controller:

- every landing at the envelope's edge (any landing four rows up, and the furthest landing of
  each lower rise);
- every gap, and every step of three rows or more, with a ceiling within four rows of the head.

Each jump is tried eight ways: Jump held to the top or let go after 12, 6 and 3 frames, from the
middle of the launch cell and from 6 px on toward the landing. He steers in the air and walks on
if he comes down early on the landing's own floor or on a ramp that leads to it. Wind, wrong
gravity, pods, deep water, ladders and time-locked water are the checker's other moves and are
left out; so are the guardians' arenas, which passes 707 to 719 played with their guardians.

- **884 jumps in 78 rooms. Every one is made, and in two ways or more.** The new jump breaks no
  ordinary room's plain jumps. (Another 26 rooms have no jump of these kinds.)
- **The checker's blind spot is real, and no room is in it.** In a room of the test's own, the
  checker crosses four open cells under a ceiling at the head; the real hero, who has 10 px over
  him there, falls in every way he tries. Nothing on the map has that shape today.
- The first surveys lost 160 jumps, then 37. All were the bot's: the feet of door shafts read as
  floors, landings on ramps, a landing short of the named cell on the same floor, a steering rule
  that shook in place on the ground, and the Crown Gate's guardian. None was a room's.

## What changed

Design bible 6.16; `levels/README.md`; no room, no number.

- **The rule (levels/README.md):** leave five open rows or more over a gap; the checker gives a
  jump its whole reach whatever hangs over it.
- **CI's limits (`.github/workflows/ci.yml`):** the test step took 42 of its 45 minutes before
  this pass and the job 54 of 55. The step may now take 60 minutes and the job 75.
- **The walk runs on every test run** and finds new rooms by itself, so a room that gains a jump
  the controller cannot make fails, whatever the checker says.

## Tests

New `tests/test_room_jumps.gd` (8 checks; the map walk takes about three and a half minutes):

- `test_every_hard_jump_in_the_ordinary_rooms_is_made` plays the 884 jumps: none lost, none made
  in fewer than two ways, and the walk itself no smaller than 800 jumps in 70 rooms.
- `test_a_ceiling_over_a_gap_loses_the_jump` builds the blind spot: the same level gap is made
  under open sky and lost under a ceiling at the head.
- `test_the_envelopes_edge_is_made_with_room_to_spare` makes the envelope's three furthest
  landings on bare ground.

Mutation check: with the jump's light top made heavy (`apex_gravity_multiplier` 1.0, a 48 px
jump), the map walk loses jumps in the High Boughs and the Heart Stair among others, and all
three bare-ground shapes fail (4 checks). A first mutant, `jump_height` 40, changed nothing: the
light top carries a held jump to nearly the same height from a slower launch, which is worth
knowing about that number.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Every ordinary room's hardest plain jumps are played on the new jump. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | The suite is about three and a half minutes longer. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The independent grade follows this pass (every fifth). Sean's first item, the ordinary rooms, has
three walks left, each a pass like this one: the wall climbs (two walls, or a wall and a ledge:
play every climb the checker takes, held toward the ledge and let go), the drops and their drift,
and the jumps the Featherstep Boots, the Elven Stride and water give. His second item goes round
again from the first guardian with what each pass left open (pass 719's list stands). The marsh
road's rain and fog overlay is the grade's first art defect. A body in the west wall still shows
through the Root Chamber's west door.
