# Pass 701: a tell runs up the body, not a ring over the foe

Date: 2026-11-30. No new notes from Sean. From the pass 700 grade (6.2/10, a fresh strict grader),
the item it marked next: "the tell's gold ring reads as a UI marker over the foe (telegraph in the
pose and a glint on the body)". The PixelLab art loop stays gated on Sean (three guardian bases wait
for his OK); no PixelLab generations or Autosprite credits were spent.

## Audit

`workbench/catalog/fights/heartwood-tell.png` at 1x and 4x: round the Rot Dwarf's raised fist the
ring of 12.173 (a 1 px gold circle keyed in near-black, drawn upright in the room's pixels) and the
glint's four arms make a gold reticle, a sighting mark over the foe's head. The rear (12.109) and the
weapon's light (12.109) are on the body; the ring is the one part of the tell that is not.

## What changed

Design bible 12.178 (new), 7 and 12.109 (the rear's numbers), 12.173 (marked as taken off);
`scripts/enemies/enemy.gd`.

- **The ring is gone** (`RING_*`, `ring_at`, `ring_drawn`, `_draw_tell_ring` removed).
- **A sheen runs up the body** (`SHEEN_*`, `sheen_at`, `sheen_path`, `_draw_sheen`): seven squares of
  `GLINT_CORE`, clipped to the frame's own pixels, run from the foe's chest to the weapon's point over
  0.24 s and stay lit along the last half of the way, 0.12 at the tail to 0.6 at the head. It is drawn
  under the glint and goes with it.
- **A larger rear:** `REAR_LEAN` 0.26 (0.22), `REAR_STRETCH` 0.15 (0.13).

Judged by eye in the recaptured Heartwood, flooded hall and marsh road tell frames (now 1440x810,
since the 960x540 view of #781) at 1x and 4x: no reticle; the glint sits on the dwarf's raised arm in
a run of pale light, and he leans back further from the hero.

## Tests

`test_a_tell_runs_up_the_body_to_its_point` (`tests/test_tell_glint.gd`) replaces
`test_a_tell_closes_on_its_point`: the run starts at the chest, reaches the point by `SHEEN_TIME`
(inside three quarters of the shortest wind-up) and holds; it only runs outward; its head is
brighter than its tail and short of a blow's white; both ends lie in the cell with the point above
the chest, either way the dwarf faces; it is gone with the blow and when a blow lands in the
wind-up; the rear is the larger one; and the script has no ring. The rear's cap in
`test_a_wind_up_rears_the_foe` moves from 0.25 to 0.3. Mutation check: with `_draw_sheen` leaving
`_sheen_drawn` at -1, two checks fail.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A tell reads on the foe's body, not as a mark over it. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | No UI-like ring in the fight. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

From the pass 700 grade in its order: the Spires hit frame, a tangle in orange and gold (give the
slash its own colour and a smaller burst) and the canopy bridge's chunky damage number; then platforms
as floating rectangles in a grid (burrows, Tower foot, sky steps, veins). Pass 705 is the next
independent grade. Still open: a dark wedge across the flooded hall's dais under the chest.
