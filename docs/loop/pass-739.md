# Pass 739: no shade in a room is an airbrush

Date: 2026-12-16. No new notes from Sean. His standing item (2026-12-10) went round all thirteen
guardians a second time in pass 737, and what each one left open is art, not mechanics; pass 738
took the queue's first art item and the grade that followed it is now the queue's second. This
pass takes that grade's third defect, which is the first on its list that one change answers
whole. No PixelLab generations or Autosprite credits were spent: three guardian bases already
wait on Sean's OK (the limit of three), and nothing here touches a sprite.

## Audit

The pass 738 grade reads the whole set at once and names "gaussian drop shadows under platforms
and tiles", asking for "a hand-drawn 2 to 4 px occlusion band or a dithered two-step ramp". Three
of the four shades in a room already are one:

| Shade | Bible | How it is drawn |
| --- | --- | --- |
| `DeepShade` | 12.38 | 5 steps, 4 x 4 ordered dither, 2 px blocks |
| `SoffitShade` | 12.102 | the same field quantised with the same dither |
| `AirShade` | 12.66 | clean steps (`test_air_shade_falls_off_in_clean_steps`) |
| `FloorShade` | 12.157 | **one vertex-coloured triangle array per room** |

`FloorShade`'s own docstring said it: "drawn with colours at the corners of a few bands, so it
grades smoothly (no dither, no steps)". That is a true smooth alpha gradient, and it is the one
the grade would see first: a floor is the bottom of nearly every room in the set, directly under
the hero. The crop of `tower/foot` makes it plain — crisp dithered brick with a soft continuous
wash poured over it, the two reading as different media.

## What changed

Design bible 12.183 (new) and 12.157; `scripts/world/floor_shade.gd`.

- **One step grid, one dither.** The falloff is quantised to `FloorShade.LEVELS` steps, which is
  `DeepShade.LEVELS`, with `DeepShade.dither` on `DeepShade.GRAIN`-pixel blocks: the same
  thresholds, the same block size, the same origin. A floor's grain and the mass behind it are
  now one texture. This also answers, for a room's shades, the grade's separate item that
  dithering is used inconsistently with no one Bayer cell size.
- **The two shades still never stack** (12.158, pass 681). A block takes the step its centre
  wants, then eases off the step `DeepShade` has *drawn* under it rather than off that shade's
  unquantised field, so the two together land on one step grid and nothing between them grades.
- **Drawn as runs.** A row's blocks merge while both steps hold, so a flat floor's row is a
  handful of rects, not one per 2 px, and a column stops where the deep shade already holds
  everything under it as dark. `tower/foot` 3,726 rects, `evercrown/veins` 3,110,
  `sunken/source_hall` 5,863 — the order the deep shade in the same rooms already costs.

`alpha_at_pixel`, `want_at_pixel`, `combined_alpha_at_pixel` and `eased` are untouched: they are
the continuous ideal the dither follows, and every test written against them since pass 680 still
holds. `drawn_alpha_at_pixel` and `rect_count` read what is actually painted.

## Tests

`test_the_floor_shade_is_dithered_steps_not_a_smooth_ramp` in `tests/test_floor_shade.gd`: every
drawn opacity is one of the steps and a step of nothing is never drawn, the rects sit on the
dither's grid in `GRAIN`-pixel blocks, two steps meet side by side within a row (which flat bands
could not do), no block is more than one step off the ramp, and a full row of blocks averages
within a third of a step of it — what an ordered dither buys with the accuracy it spends.

Mutation-checked. Dropping the dither (`roundi(want / MAX_ALPHA * LEVELS)`) fails the mixed row
and the row average; drawing the unquantised want fails the step grid, the empty step and the
mixed row.

Judged by eye at 1x and 2x in `tower/foot`, `evercrown/veins` and `sunken/source_hall`, each
against a shot of the same room before. At 1x the rooms read as they did; at 2x the floor's
falloff carries the tiles' own grain instead of a wash over them.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The last airbrush in a room is gone and all four shades share one dither, but the backdrops are still smooth gradients and three guardian bases wait on Sean's OK. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | A floor's shade is now a few thousand rects where it was one triangle array, built once per room load; the room load and settle budget holds. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.8.

## Next

The pass 738 grade's list, in its order, with the shades now answered. Its first two are the
large ones: pixel density is inconsistent across the set (Skyrend and Snapcrown drawn at two to
three times the hero's feature size, and the fight frames captured at a different world zoom from
the room pictures) — note that `spires/roost`, Skyrend's arena, is the one `camera: wide` room in
the game and so renders at zoom 1.6 where every other room renders at 2, which is a whole-room
non-integer density and worth taking first; and the backdrops are smooth gradients and blurs
rather than pixel art, named by three grades running. Behind them: old Hearthroot, which six
gradings have called a different game, and the grade's own cheapest item, that no frame in the
set has a foreground occlusion layer at all. One small mechanical item is still open from pass
733: `fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png` frame both actors in the
bottom fifth of a crop clamped to a tall room's top.
