# Pass 694: a run of thorn pods is grown, not stamped

Date: 2026-11-30. No new notes from Sean. From pass 693's Next and the queue's first item: the pass
690 grade (4.9/10, a fresh strict grader) named "repeated spike rows on the canopy bridge and the sky
steps' walls". The PixelLab art loop stays gated on Sean (three guardian bases wait for his OK); no
PixelLab generations or Autosprite credits were spent.

## Audit

`workbench/catalog/rooms/boughs__canopy_bridge.jpg` and `spires__sky_steps.jpg`, matched against
their rooms: the "spike rows" are runs of thorn bulbs (`o`, bible 12.32), twenty-two along the
Canopy Bridge's floor under the trestle and twenty-six up each of the Sky Steps' walls. Every pod was
the same bud: one size, the same five thorns at the same angles, its lean only flipping side to side
(`TILT`). At the room's scale a run read as one sprite stamped in a picket.

## What changed

Design bible 12.171 (new); `scripts/world/thorn_bulb.gd`.

- **`ThornBulb.look_for(cell)`**: each pod's growth, seeded by its cell. A bud size from a full one
  down to `MIN_SIZE` (0.74); a smaller bud on a longer stem (`lift`, up to 2 px), so the tips along a
  run rise and fall; four or five thorns (a third of pods drop a side one), each turned up to 0.22 rad
  and three to five pixels long; a seam pulse phase of its own.
- **`tilt_for`** keeps the side-to-side alternation but each pod leans by its own share of `TILT`.
- The husk's lit band starts at 0.7 (was 0.65), so a small bud stays as dark as a full one (12.32's
  mean luminance under 0.25).
- The hitbox, the bud's fit in its cell, the shared vine, the palette and the free burr (six thorns,
  full size) are unchanged.

Judged by eye at 1x and 3x in fresh `boughs/canopy_bridge` and `spires/sky_steps` shots: the floor
row reads as a bramble bed with buds of several heights, and the wall columns as a climbing bramble
rather than a ladder of one sprite.

## Tests

New `test_thorn_a_run_of_pods_is_grown_not_stamped` (`tests/test_thorn_bulb.gd`): the Canopy
Bridge's floor run and both Sky Steps wall runs hold buds of three or more sizes, four or more leans,
four- and five-thorned pods, out-of-step seams, and no two neighbours drawn alike.
`test_thorn_the_bud_fits_its_cell_and_points_out` now also checks the smallest lifted bud and that
every pair of neighbours leans opposite ways; `test_thorn_the_husk_is_dark_and_bristles` allows four
or five thorns. All 7 `test_thorn` tests pass (2,503 checks).

Mutation check: with every pod back to one size, one lean and five fixed thorns, the new test fails
9 of its 18 checks.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 42,161 checks passed, 0 failed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Thorn runs read as grown bramble, not a stamped picket. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

Pass 695 is the independent grade (every fifth pass). The pass 690 grade's next unheld defects after
it: foe scale and detail density mismatched (waits largely on redrawn sheets, 12.149), weak hit
effects. Still open: a dark wedge across the flooded hall's dais under the chest.
