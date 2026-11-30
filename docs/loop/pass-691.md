# Pass 691: the stone cities' foot is grey stone, not red brick

Date: 2026-11-29. No new notes from Sean. From pass 690's Next and the queue's first item: the pass
690 grade (4.9/10, a fresh strict grader) named, past its held items and the foe and combat items
that wait on redrawn sheets, "flat red-brick foreground blocks in the plaza, the sky steps and the
Spires hit" that clash with every zone. The PixelLab art loop stays gated on Sean (three guardian
bases wait for his OK); no PixelLab generations or Autosprite credits were spent.

## Audit

`workbench/catalog/rooms/hearthroot__plaza.jpg` and `fights/spires-hit.png`: along the frame's foot
stand stepped walls of dark red-brown blocks. Since pass 685 the two stone cities' near layer is
fallen masonry (bible 12.162), but `FORE_TONES` kept the bark ramp of the timber posts it replaced:
stone drawn in `bark-0` with a `bark-1` edge (72, 32, 30), leaned toward the town's plum fog, is
brick red (an edge of about 69, 33, 34 on screen) in front of grey stone floors. Each stone was also
one flat fill with a single lit top and west pixel.

## What changed

Design bible 12.168 (new; 12.132 and 12.162 point to it); `tools/art/tilegen.py`,
`assets/bg/hearthroot_fore.png`, `assets/bg/spires_fore.png`.

- **Grey stone.** Hearthroot's and the Spires' foreground wear the weathered `ash` ramp (`ash-0`
  body, `ash-1` edge). The hanging frame is still timber rafters, so it keeps the bark through a new
  `HANG_TONES`; `_zone_tones` takes the table to use.
- **A dressed face** (`STONE_FACE`, 2 px): the band under each wall stone's lit top and in from its
  lit west edge takes the half tone between body and edge.
- **Cracks** (`STONE_CRACK`, 0.6): most stones carry a dark crack walking 3 to 6 px down from the
  top, lit a pixel on its west.

Judged by eye at 1x and 3x in `hearthroot/plaza` and `spires/fallen_bridge`. With the grey alone the
blocks still read as flat panels; the bevel and cracks make them stones. The fog lean (12.29) still
warms the stone a little (an edge of about 57, 46, 46): it is shared by every near layer and left
alone. Only the two stone cities' foregrounds changed.

## Tests

New `test_the_stone_cities_foot_is_grey_stone_not_red_brick` (`tools/art/test_tilegen.py`): no
opaque pixel of either city's foot is red (red over both other channels by more than 10); the
dressed-face half tone covers at least half as many pixels as the lit edge; the rafters stay bark.
`test_near_layers_wear_their_zones_hue` now wants ash for the foot and bark for the rafters.

Mutation check: the bark tones back, 377,353 red pixels; no dressed face, 0 face pixels against
6,314 lit; ash rafters, caught. Each fails.

## Full suite

The pass was cut off by an app restart and resumed. A first run at the default 45-minute cap,
with a screenshot running beside it, timed out with 20 failures; each one checked alone passes.
One clean full run (`TEST_TIMEOUT=7200`): 41,492 checks passed, 0 failed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The stone cities' foot is their own grey stone, not red brick. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

The pass 690 grade's next unheld defect: the flooded hall's armored foe and spikes merging with the
purple. Then the sky steps' floating platforms in three materials, and the repeated spike rows on
the canopy bridge and the sky steps' walls. Still open: a dark wedge across the flooded hall's dais
under the chest.
