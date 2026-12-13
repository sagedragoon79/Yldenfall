# Pass 722: the ordinary rooms' drops and the drift under them are played on the new movement

Date: 2026-12-13. No new notes from Sean. Top of the queue (Sean, 2026-12-10, after PR 795 made
lab A the game's movement): "walk every zone on the new feel and fix what it breaks". Passes 720
and 721 walked the ordinary rooms' plain jumps and wall climbs. This pass is the drops. No
PixelLab generations or Autosprite credits were spent.

## Audit

The reach checker lets a fall begin wherever a walk or a jump can put the body, and end straight
under it. A walk off a ledge drifts up to four columns in the ledge's own row (`Reach.DROP_DRIFT`);
a jump falls from any cell of its envelope that has no floor. It asks only that the column under
that cell is clear: not how far a one-row fall carries, nor whether the jump fits under what
hangs over the gap.

A scripted hero with no abilities played, in its real room with the real controller, every pair
of floors the checker joins by such a fall. He tries up to six of the checker's routes, six ways
each: run off the edge with a run-up, jumped where he stands (held to the top, 12 frames, 4
frames), and jumped at a run as he leaves his cell (held, or 6 frames). Wind, wrong gravity,
pods, deep water, ladders and time-locked water are left out, as in passes 720 and 721, and so
are the guardians' arenas.

- **The survey: 804 pairs of floors in 104 rooms** (after leaving out some 800 plain steps straight
  down beside a ledge or through a one-way floor). All but eleven are made in two ways or more.
- **One is lost for good: the Sapwell Deeps' chest.** Its shelf is one row below a hung platform
  and four cells off, under a roof at the hero's head. The checker jumps it. The real jump cannot
  rise, and a run off the edge falls one row in 0.18 s and clears two cells. Nothing else leads
  to the shelf, so the chest (100 gold) could be had only with the Elven Stride, where the
  checker and `tests/test_reachability.gd` said anyone could.
- **Ten are lost or made one way, with another way round**: the Spire Stair's four-cell gap
  under its roof (the same shape as the Sapwell's), the Crown Lookout's and the Mine Mouth's
  long jumps past a middle platform, three by the North Bough's one-cell pits, and the West
  Gate's and Old Hearthroot's hops clean over a block, two each. Each pair of floors is joined by comfortable drops the long way.
- **58 pairs in 26 rooms are joined by nothing plainer**, and those are the walk the suite keeps.
- The first survey took over nine minutes: listing the routes of wide floors cost more than
  playing them. The kept walk takes about 20 seconds.

## What changed

Design bible 6.16; `levels/README.md`; one room; no code outside the tests.

- **The Sapwell Deeps (`levels/heartwood/sapwell_deeps.room`):** the top platform is seven tiles
  long (it was five), so the gap to the chest's shelf is two cells and he runs off onto it.
- **The rule (levels/README.md):** under a ceiling within four rows of the head, a gap is two
  cells at most, also where the far floor is lower, or the far floor has another way up.
- **The walk runs on every test run** and finds new rooms by itself.

## Tests

New `tests/test_room_drops.gd` (11 checks):

- `test_every_drop_in_the_ordinary_rooms_is_made` plays the 58 drops: none lost, none made in
  fewer than two ways unless comfortable drops join the same floors, and the walk no smaller
  than 50 drops in 22 rooms.
- `test_a_ceiling_at_the_head_loses_a_drop_past_two_cells` builds the Sapwell's gap in a room of
  its own: made under open sky, lost under a roof at the head, made at two cells under that roof.
- `test_a_drift_is_made_on_a_short_fall_and_a_long_one` plays the checker's furthest drift over
  falls of one, eight and fourteen rows.
- `test_the_sapwell_deeps_chest_shelf_is_reached` plays the room and asks that the shelf is one
  of its drops, three columns off the platform.

Mutation check: with the Sapwell's five-tile platform put back, the map walk loses that drop and
the room's own test fails (3 checks).

Full suite on this PC: 44,571 checks passed and 1 failed, a wall-clock budget
(`test_every_room_loads_and_settles_inside_the_budget`: `evercrown/proving_scar` loaded in 530 ms and
`spires/broken_shrine` in 623 ms against 500). This pass touches neither room. Run on its own twice
straight afterwards, the test passed both times (3 checks, 0 failed): the PC was busy during the long
run, as in passes 714, 718 and 719. CI's run passed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Every ordinary room's drops are played; the Sapwell Deeps' chest can be had again. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | The suite is about half a minute longer. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

Sean's first item has one walk left: the jumps the Featherstep Boots, the Elven Stride and water
give (the Boots' way back over a wall's lip is one of them, and so are the ceiling doors a climb
reaches). His second item goes round again from the first guardian with what each pass left open
(pass 719's list stands). The Spire Stair's four-cell gap under its roof reads as a jump and is
not one: close it to two cells or open the roof. The marsh road's rain and fog overlay is the
grade's first art defect. A body in the west wall still shows through the Root Chamber's west door.
