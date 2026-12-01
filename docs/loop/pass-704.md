# Pass 704: the Sunken Spring's deep wall is calm, and its patches are great blocks

Date: 2026-12-01. No new notes from Sean. From the queue, the pass 700 grade's next item (pass 703's
Next): "stair-stepped border edges and the source hall's noisy brick". This pass takes the brick; the
border edges are next. The PixelLab art loop stays gated on Sean (three guardian bases wait for his
OK); no PixelLab generations or Autosprite credits were spent.

## Audit

`workbench/catalog/rooms/sunken__source_hall.jpg` and a fresh 1080p shot of `sunken/source_hall`, at
3x on the wall under the basin. Two causes, both in the zone's atlas, not in the room:

- The darkened tiers have two to four field tiles each, and every one carried a travertine pore, a
  mineral drip and often a hairline crack. With so few tiles, each mark came back every other tile:
  the deep wall was a grid of the same crack, dash and drip.
- The second coursing (12.91) laid three thin courses (5, 6 and 5 world px) inside the zone's two
  courses of 8, so stretches of the wall were finer brick beside the ashlar: the pass 695 grade's
  "brick at a different pixel scale".

The canopy bridge's stepped outline was looked at too. Its vaults already carry haunches (12.78); what
still steps is a 45-degree haunch followed by a flat run of two or three tiles, and the tiers' tone
squares behind the edge. That wants its own pass.

## What changed

Design bible 12.181 (new) and a note in 12.91; `tools/art/tilegen.py`, `assets/tiles/sunken.png`.

- **Calm deep tiers** (`spring_calm`): a darkened Sunken field tile (row 6's interiors, row 7's MID
  and DEEP variants, row 9's blends) keeps its joints, lit edges and the odd chip, and carries no pore,
  drip or crack. The surface field's three variants and the wall faces keep all their wear.
- **Great-block patches:** `PATCHES["sunken"]` is one course a tile tall, about a tile long a block.

Judged by eye at 1x and 3x in the source hall, before and after: the deep wall reads as one dark
masonry field, and the relaid stretches as heavier stone of the same build.

## Tests

New `test_sunken_deep_tiers_are_calm_and_its_patch_is_great_blocks` (`tools/art/test_tilegen.py`):
each darkened seed is calm, carries no more wear than a chip, has no drip stain and no shade in a
block's middle but a chip's; a surface variant still cracks; the patch's courses are no smaller than
the wall's. `tests/test_stone_patches.gd` now counts the Sunken patch's one bed joint. Mutation check:
with the pores, drips and cracks put back on the deep tiers, the new test fails (a drip on seed 102).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The Sunken wall is one scale and calm in its depth; edges still step. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

Pass 705 is the next independent grade. Then, from the pass 700 grade in its order: stair-stepped
border edges (the canopy bridge: a haunch then a flat run, and the tiers' tone squares behind the
edge); then no focal or rim light (Tower foot, veins, flooded hall). Still open: a dark wedge across
the flooded hall's dais under the chest.
