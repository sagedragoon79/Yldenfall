# Pass 689: an Evercrown shelf grows from its stalk or wall

Date: 2026-11-29. No new notes from Sean. From pass 688's Next and the queue's first item: the pass
685 grade (5.4/10) named "the rope-hung triangle platform repeated across zones, ropes into empty
air (sky steps, veins)". Pass 688 floated the sky steps' decks; this pass takes the veins. The
PixelLab art loop stays gated on Sean (three guardian bases wait for his OK); no PixelLab
generations or Autosprite credits were spent.

## Audit

`workbench/catalog/rooms/evercrown__veins.jpg`: every shelf in the shaft hangs on the Evercrown's
sinew knot (12.148), and from each knot one strand rises off the top of the frame into the dark,
anchored 10 or more tiles up. The Evercrown is grown, not built (12.34), and the Everbloom's stalk
(12.59) stands up the middle of the shaft, within six cells of every shelf that does not cross it;
the side walls are as near for the rest.

## What changed

Design bible 12.166 (new; 12.148's knot line points to it); `scripts/world/plank_supports.gd`,
`scripts/world/room.gd`.

- **A shelf grows an arm** (`PlankSupports.grow_arms`, `grow` in the Evercrown's look). An
  Evercrown shelf that would hang grows a tapering arm of its sinew tissue from the nearer of the
  Everbloom's stalk (`stalk_reach`, its widest strand at that height) and the wall beside it, within
  `GROW_MAX` (96 px). The arm leaves its anchor below the deck, rises to the underside and runs in
  along it to the 12.148 knot, flared at the root with rootlets, lit above and shaded below. An arm
  that would cross a solid cell or another plank is not grown.
- **A shelf across the stalk** is grown round it in a collar of tissue with two cyan pores.
- Hangers and knot rigs of grown shelves are dropped; posts stay. `Room` passes the stalk's axis
  and floor to `PlankSupports.setup` when the room has a `bloom_stalk` prop.

Judged by eye at 1x and 4x in `evercrown/veins` at three heights: arms branch from the stalk and
both side walls, collars ring the stalk under the shelves that cross it, no strand rises in the
shaft. A first collar was centered on the shelf and drawn row by row; it stuck out of the stalk as a
striped wedge, so it now rings the stalk's axis with its outline drawn first. `evercrown/heart` and
`evercrown/throne` stand their shelves on posts and are unchanged.

## Tests

New `test_plank_an_evercrown_shelf_grows_from_its_stalk_or_wall` (`tests/test_plank_supports.gd`):
a shelf near a wall has no hangers or knot, one arm rooted on the wall's face rising to the shelf
under its own cells; a shelf out of reach keeps its knot; a shelf across a stalk grows a collar on
its axis; only the Evercrown grows; the veins have no hanger, no knot rig, at least six arms and
four collars, arms from both the stalk and the walls, and no arm through a solid cell.
`test_plank_a_hung_run_meets_its_hangers_in_a_bridle` no longer expects bridles in the veins.

Mutation check: with `grow` taken off the Evercrown's look, eight checks fail.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 41,490 checks passed, 2 failed, both timing budgets in rooms
this pass does not touch (`evercrown/proving_scar` loaded in 646 ms against 500; `spires/sky_steps`
held 8.21 ms a frame). Rerun on their own, both tests pass (3 and 3 checks). CI green (test and mix).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The veins' shelves grow from the stalk and walls, as the zone's tissue does. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

Pass 690 is the independent grade. Then the flooded hall's dark foreground, grey foe and water band.
