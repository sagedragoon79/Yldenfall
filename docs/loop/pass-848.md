# Pass 848: a landed hit has weight, and the kennels show their king

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 847 grade names the hit in the King's Kennels the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The arc | 42 px tall, from the hero's shoulder to the floor, between the two bodies |
| The spark | three ruled wedges in one tone |
| The recoil | a lean, which a hound wider than it is tall hardly shows |
| The chips | within 22 px of the body's middle, so mostly behind it |
| The king | his right side behind a pier, his chest behind the chest's ledge |

## Fix

- **A standing cut comes from behind the hero, over his head and down.** Its front ends where it did. The back cut has sheets of its own.
- **The spark is torn**, with a hot heart and pieces broken off, and the bite throws a short flare at the foe's edge.
- **The blow tips the foe over its far foot.**
- **The chips are strung out along the blow.**
- **The kennels' king and pillars are slid by hand**, so he stands whole under the great vault from the middle of the room to its east end.

No damage, reach, timing, knockback or hit-stop changed. PixelLab: nothing spent.

Before (left) and after: `shots/pass-848-hits.png`. The kennels: `shots/pass-848-kennels.png`.

## Found on the way

The torn spikes thinned to slivers the engine could not fill as the burst faded, and logged errors. The runner fails a test that logs one, so the focused run caught it. A sliver is skipped now.

## Tests

- New: `test_a_standing_cut_sweeps_over_the_hero`, `test_the_spark_is_torn_and_the_bite_flares`, `test_a_blow_tips_a_foe_over_its_far_foot`, `test_the_kennels_king_stands_clear_of_the_masonry`.
- Restated in `test_the_slash_smear_plays_the_vfx_sheet`: the first frame's height is 50 to 66 px (34 to 44), the heavy one's 60 to 78 (44 to 56), and the back cut plays its own sheet. It asked for the first one turned over.
- Mutation checks: no tip, a tip about the wrong foot, an edge with fewer barbs, a flare on the hero's side, the king behind the ledge and the back cut on the first cut's sheet each fail.

The result of the local suite is in the pull request.

## Bible

New 12.271; pointers from 12.239 and 12.269.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A hit shows its cut, its force and its recoil in one frame. |
| World and level design | 15 | 98 | The kennels show their landmark, though not from the west door. |
| Art cohesion | 15 | 98 | The Threshold's backdrop is still cruder than its bud. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Backdrops in coarser pixels than the sprites (the Spires, Vorrhallow): repaint them at the canvas's own grain.
- Stair-stepped vaults (the kennels, the Smelter, the Fallen Bridge, the Flooded Hall, the Roost): broken masonry several tiles wide.
- Skyrend's dive: no island behind her lane, brighter talons and landing mark.
- The Threshold's jagged backdrop.
- One spike comb in five zones: a hazard for each.
