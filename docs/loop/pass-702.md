# Pass 702: the cut is steel, the burst is smaller, and a number is fine

Date: 2026-12-01. No new notes from Sean. From the queue, the pass 700 grade's next item (pass 701's
Next): "the Spires hit frame a tangle of hero, arc, burst and beetle in orange and gold" (give the
slash its own colour, a smaller burst) and "a chunky damage number on the canopy bridge". The
PixelLab art loop stays gated on Sean (three guardian bases wait for his OK); no PixelLab
generations or Autosprite credits were spent.

## Audit

`workbench/catalog/fights/spires-hit.png` and `boughs-hit.png` at 4x: the smear sheet is cream, the
burst's spikes are white in an orange rim, the glow is warm gold, and the Bark Beetle has orange
plates, so the cut, the burst and the beetle are one warm mass. `rooms/boughs__canopy_bridge.jpg`:
the heavy blow's gold 14 draws at three font texels a world pixel, 21 px of glyph in a 3 px black
outline, as tall as the mantis.

## What changed

Design bible 12.179 (new), 12.130 and the damage numbers paragraph in 14 point to it;
`scripts/fx/slash_fx.gd`, `scripts/fx/hit_spark.gd`, `scripts/fx/damage_number.gd`,
`scripts/ui/pixel_font.gd`.

- **The cut is steel:** the smear sheet is tinted `SlashFx.BLADE` (b4d2ff); the code look and the
  thrust draw in the same steel. Warm colours stay with the impact.
- **A smaller burst:** `BURST_REACH` 24 (34). A first try also narrowed `BURST_INNER` to 8; that
  closed the open middle onto the 16 px star (`test_a_spark_bursts_wide_round_an_open_middle`), so
  it stays 10.
- **Numbers in half pixels:** `DamageNumber` is drawn at `1 / GameCamera.DETAIL` scale; `SIZES` are in
  half pixels (a cut 3x the font, 10.5 world px of glyph; a heavy blow 4x, 14), with a 2 half-pixel
  outline (`OUTLINE_PX`, through a new `outline_px` argument to `PixelFont.draw`).

Judged by eye at 1x and 4x in the recaptured fight frames, and in the thicket road and the fallen
bridge with `--damage-numbers` 8 and 14 frames after the hit: the steel arc reads apart from the
warm star and spikes, and the 2 stands small and crisp over the foe's head.

## Tests

New `test_the_cut_reads_apart_from_the_burst_and_the_number_is_fine` (`tests/test_hit_impact.gd`):
the smear's tint, edge and heavy colour are cool; the burst reaches 20 to 26 px; a number draws at
half scale, a heavy glyph at most 14 world px, a cut's at least 10 and smaller, and a one-pixel
outline. `test_damage_numbers_show_what_each_blow_dealt` moves to 3x and 4x, and the burst's reach
check in `test_a_spark_bursts_wide_round_an_open_middle` to 22 px. Mutation check: without the
tint and the half scale, four checks fail.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The cut and the impact read apart. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Finer numbers in the sprites' grain. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

From the pass 700 grade in its order: platforms as floating rectangles in a grid (burrows, Tower
foot, sky steps, veins); then stair-stepped border edges (canopy bridge) and the source hall's noisy
brick. Pass 705 is the next independent grade. Still open: a dark wedge across the flooded hall's
dais under the chest.
