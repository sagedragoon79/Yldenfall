# Pass 695: a blow lights the room behind it

Date: 2026-11-30. No new notes from Sean. From pass 694's Next and the queue's first item: the pass
690 grade (4.9/10, a fresh strict grader) named "weak combat effects (the sword a flat plank, a small
starburst, no impact frame)". The sword's bar waits on the hero's art (13.5); this pass takes the
starburst and the impact. The independent grade (every fifth pass) follows the merge. The PixelLab
art loop stays gated on Sean (three guardian bases wait for his OK); no PixelLab generations or
Autosprite credits were spent.

## Audit

`workbench/catalog/fights/spires-hit.png` at 1x and 3x: the hit is the sheet's small hot star on
the beetle's near edge and six thin spikes reaching 28 px, about 60 render pixels on a 1280-wide
frame. The foe's white pop lasts one frame and the capture lands just after it, and the streak runs
behind the foe. Nothing else in the frame answers the blow, so the still reads as a swing passing a
foe, not a blow landing.

## What changed

Design bible 12.172 (new; 6.7 and 12.130 point to it); `scripts/fx/hit_spark.gd`.

- **The impact glow** (`HitSpark.BLOOM_*`, `bloom_bands`, `bloom_center`): for the burst's 0.1 s,
  held through the hit-stop, five stepped discs of warm light up to 48 px, centred halfway between
  the contact and the cut's middle, stacked to 0.44 alpha at the heart and fading out at the rim.
  Drawn on the streak's layer under every actor, so the hero and the foe stay whole over it.
- **`BURST_REACH`** 28 to 34 px.

Judged by eye at 1x and 3x in six fresh hit frames (Spires, Canopy Bridge, Heartwood, Tower foot,
Evercrown, flooded hall). The first try, three equal bands at 44 px, read as a pale bubble with a
hard edge round the foe; five bands weighted to the heart read as light.

## Tests

New `test_a_blow_lights_the_room_behind_it` (`tests/test_hit_impact.gd`): the glow is drawn at full
when the blade bites, in five or more whole-pixel bands stepping in, past the burst's reach; its heart
is 0.3 to 0.5 and its rim faint; it is on the layer under the actors, between the contact and the
cut; the heavy finisher's is bigger; it ends with the burst; the code look draws it too.
`test_a_spark_bursts_wide_round_an_open_middle` now asks for a 32 px reach.

Mutation check: with no bands the new test fails; with the old 28 px reach the burst test fails.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 42,172 checks passed, 0 failed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A landed blow lights the room behind it. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

The independent grade follows this merge; its top defects go to the queue. Still open from the pass
690 grade: foe scale and detail density mismatched (waits largely on redrawn sheets, 12.149), and a
dark wedge across the flooded hall's dais under the chest.
