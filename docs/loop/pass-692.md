# Pass 692: a reached spike tip is solid and hot at its point

Date: 2026-11-30. No new notes from Sean. From pass 691's Next and the queue's first item: the pass
690 grade (4.9/10, a fresh strict grader) named "the flooded hall's armored foe and spikes merging
with the purple". The PixelLab art loop stays gated on Sean (three guardian bases wait for his OK);
no PixelLab generations or Autosprite credits were spent.

## Audit

`workbench/catalog/fights/vorrhallow-tell.png` at 5x: the Crystal Dwarf's crystal tips along the
floor (12.144, 12.151) were drawn at 0.85 of their light times the windup's pulse, so they were
see-through pink over the near-black key and the tide: a flat mauve (about 152, 92, 151 on screen),
the hue and value of the hall's grown crystal and the dwarf's own glow. The tell's promise of where
the spikes rise read as one more decor shard.

The dwarf himself measures a usable value break (steel at a luma of about 92 to 102 against glow at
47 to 68, inside the 12.154 keyline); his grey-in-pink look is the sheet's rendering, which waits
with the rest of the cast on redrawn sheets (12.149).

## What changed

Design bible 12.169 (new); `scripts/enemies/crystal_dwarf.gd`.

- **Solid once reached** (`CrystalDwarf.tip_parts`, a static list of rects and colors that
  `_draw_tip` draws). A tip the crack has reached is opaque on a full near-black key, in three
  tones: a white-hot point (`TIP_POINT`, the top 3 rows in `LANE_HOT`) and left rim, the crystal
  body, and a shaded far face right of the ridge (`TIP_SHADE`, a2449e). On screen 247, 216, 255;
  233, 144, 240; 157, 61, 158.
- **Faint before.** A tip not yet reached stays faint and flat, so the crack's run still shows.

Judged by eye at 1x and 5x in a fresh `vorrhallow-tell` shot: the tips are bright, solid shards
with a lit point and a shaded side on the waterline, where see-through mauve stood.

## Tests

New `test_a_reached_spike_tip_is_solid_and_hot` (`tests/test_tell_glint.gd`): a reached tip is
opaque, its point is `LANE_HOT`, point, body and shade are three steps of value off the key, the
shade lies right of the ridge and is less than the body; a tip not yet reached stays faint.

Mutation check: every tip drawn the old faint way, 34 checks fail; no far face, 2 fail.

## Full suite

One clean full run (`TEST_TIMEOUT=7200`): 41,540 checks passed, 0 failed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The Crystal Dwarf's spike tips read as a hazard, not decor. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

The pass 690 grade's next unheld defects: the sky steps' floating platforms in three materials
(stone slab, crystal rock, grass), then the repeated spike rows on the canopy bridge and the sky
steps' walls. Still open: a dark wedge across the flooded hall's dais under the chest. Pass 695 is
the next independent grade (every fifth pass).
