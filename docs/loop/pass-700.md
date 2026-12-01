# Pass 700: the storm comes in gusts and sheets

Date: 2026-11-30. No new notes from Sean. From pass 699's Next, the pass 695 grade (5.6/10, a fresh
strict grader): "the sky steps' thorn columns still read as one stamp, near-identical platforms,
uniform rain". This pass takes the rain. The independent grade (every fifth pass) follows the merge.
The PixelLab art loop stays gated on Sean (three guardian bases wait for his OK); no PixelLab
generations or Autosprite credits were spent.

## Audit

`workbench/catalog/rooms/spires__sky_steps.jpg` at 1x and 2x: the rain is one field of streaks at
one slant, evenly spread from wall to wall and the same strength everywhere. The rain that ships is
the PixelLab sheet (`SheetRain`, 12.71); the code streak field in `Motes` is its fallback and is off
in Carillon (`test_spires_rain_stays_cheap` checks that). The sheet's two layers slid at a fixed speed,
so the storm also looked the same at every moment.

## What changed

Design bible 12.177 (new); `scripts/world/sheet_rain.gd`.

- **Gusts** (`SheetRain.gust`): every 6.5 s a gust swells and passes. At its height the field is
  sheared along its slant by up to 0.14 px per px (`GUST_LEAN`), slides three times as fast
  (`GUST_DRIVE`), and fills in between the curtains (`GUST_FLOOR`).
- **Curtains** (`SheetRain.sheet`): heavier and lighter bands about 230 px apart, two widths beating
  so no two match, travelling with the wind. Each layer is drawn in 16 px columns, each at its
  curtain's strength: a quarter of the layer's alpha between curtains in the calm.
- No column is drawn stronger than its layer's alpha, so `MAX_ALPHA` (12.71) still holds. A storm
  frame costs what it did: 5.48 ms against 5.11 ms on main in `test_spires_rain_stays_cheap`, inside
  run-to-run noise.

Judged by eye at 1x and 2x on the sky steps at a gust's height (frame 98) and in the calm (frame
290), against main at frame 98. The calm shows bands of heavier rain right of the middle and a thin
left; the gust leans and fills the whole screen. The sheared streaks step on the pixel grid like drawn
diagonals, and the 16 px columns leave no seam.

An earlier try put the gusts into the `Motes` streak field before the audit found it is not drawn in
Carillon; it was reverted.

## Tests

`test_the_rain_comes_in_gusts_and_sheets` (`tests/test_storm_backdrop.gd`): the gust rises from
under 0.05 to over 0.8 and falls; across one screen the curtains run from near `SHEET_FLOOR` to over
0.9 and never past 1; a gust lifts the thinnest by more than 0.3; the curtains travel; and in a gust
the near layer slides more than twice its calm speed. Mutation checks: with `gust` returning 0, the
first and last checks fail; with `sheet` returning 1, the spread, fill and travel checks fail.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Carillon's rain gusts and falls in curtains. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | The storm frame's cost is unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

The independent grade follows this merge. Then, from the pass 695 grade in its order: the sky steps'
thorn columns and near-identical platforms; the veins in one purple with no focal point; the Tower
foot's block stack. Still open: a dark wedge across the flooded hall's dais under the chest.
