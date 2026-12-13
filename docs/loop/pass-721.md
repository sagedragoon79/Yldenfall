# Pass 721: the ordinary rooms' wall climbs are played on the new movement

Date: 2026-12-12. No new notes from Sean. Top of the queue (Sean, 2026-12-10, after PR 795 made
lab A the game's movement): "walk every zone on the new feel and fix what it breaks: jumps that
only the old 72 px arc or a one-wall climb made". Pass 720 walked the ordinary rooms' plain jumps
and left three walks. This pass is the first of them, the wall climbs. No PixelLab generations or
Autosprite credits were spent.

## Audit

Since 2026-12-10 a wall gives one jump, so a climb is two facing walls, or a wall and a ledge.
The reach checker models it in tiles (`Reach._climb`): a catch up to four rows over the floor, a
wall jump that rises up to four rows more and lands up to six columns off, or crosses up to seven
columns to a facing wall and jumps again.

A scripted hero with the Climbing Glove alone played, in its real room with the real controller,
every ledge the checker reaches from a floor by a climb and by nothing plainer (the same room
with no abilities). He follows the checker's own walls. Each climb is tried on up to six of the
checker's routes, six ways each: the kick at the top of the rise, a moment into the cling, or at
the row where the checker's model catches the wall, with Jump held or let go after the last kick.
A long climb counts as made when shorter made climbs and plain movement join its floor to its
ledge. Wind, wrong gravity, pods, deep water, ladders and time-locked water are left out, as in
pass 720, and so are the guardians' arenas.

- **43 climbs in 18 rooms. 40 are made in two ways or more as the checker models them**, and
  three long ones (the feet of the Heart Stair and the Meteor Rise, and the Fungus Shaft's
  alcove) are made of shorter climbs.
- **A chimney one tile wide was not a climb.** The Sorting Floor's chute, one tile between the
  west wall and the ore bin, is climbed wall to wall by the checker, and bible 6.3 says two walls
  are a climb. The controller looked east first: with a wall at each hand, the spent east wall
  hid the west one and he hung there. Nothing needs that bin's top, so no route was closed.
- **The Heartwood Rise's Mana Dew could not be taken with the Glove alone.** It lay on a plug two
  tiles wide across the top of a three-tile shaft, over a neck of one tile. One wall climbed like
  a ladder used to thread it. On two walls he crosses under the plug as he rises, strikes it,
  and is batted from wall to wall beneath it. In rooms of the test's own the neck is passed from
  five floor heights of six and lost from the sixth; from that room's floor it is lost every way.
- The first surveys lost 73 climbs, then 10, then 5. Most were the bot's: long climbs counted
  before the short ones that make them, and a bot that leaned on the wall before it jumped and so
  walked under a door's lintel or a shaft's lip.

## What changed

Design bible 6.3 and 6.16; `levels/README.md`; one room; one line of the controller.

- **The chimney (`Player._update_wall_contact`):** with a wall within reach on both sides, the
  wall he did not jump from last gives the jump. Two walls three tiles apart and two walls one
  tile apart are now the same climb. One wall is still never a ladder.
- **The Heartwood Rise (`levels/heartwood/heartwood_rise.room`):** the plug is a shelf of one
  tile under the Dew, at the west wall. The last wall jump lands on it from the east wall. The
  Dew has not moved.
- **The rule (levels/README.md):** a ledge at the top of a climb stands beside the shaft or
  covers a third of it at most.
- **The walk runs on every test run** and finds new rooms by itself.

## Tests

New `tests/test_room_climbs.gd` (8 checks; the map walk takes about a minute):

- `test_every_climb_in_the_ordinary_rooms_is_made` plays the 43 climbs: none lost, none made in
  fewer than two ways, and the walk no smaller than 36 climbs in 15 rooms.
- `test_two_facing_walls_are_climbed_and_one_tile_apart_too` climbs shafts three, five and one
  tile wide in rooms of its own.
- `test_a_neck_only_one_wall_climbed_is_lost_and_a_shelf_is_made` builds the old Dew's plug and
  the new shelf at six heights over the floor: the plug is lost at one height or more, the
  shelf is made at all six.

Mutation checks: with the controller's east-first look put back, the Sorting Floor's chute and
the one-tile shaft are lost (3 checks fail). With the Heartwood Rise's old plug put back, its Dew
is lost in every way.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | A chimney one tile wide is a climb, as the two-wall rule says. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Every ordinary room's wall climbs are played; the Heartwood Rise's Dew can be taken again. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | The suite is about a minute longer. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

Sean's first item has two walks left, each a pass like this one: the drops and the drift under
them, and the jumps the Featherstep Boots, the Elven Stride and water give (the Boots' way back
over a wall's lip is one of them, and so are the ceiling doors a climb reaches). His second item
goes round again from the first guardian with what each pass left open (pass 719's list stands).
The marsh road's rain and fog overlay is the grade's first art defect. A body in the west wall
still shows through the Root Chamber's west door.
