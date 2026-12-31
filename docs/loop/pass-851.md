# Pass 851: the Veins climb a wounded stalk, inside a flower

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 850 grade names the Veins the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The stalk | three thin strands drawn in code, in the shelves' own violet, about 50 px thick |
| The core's health on it | six hairline channels |
| Where a shelf crosses it | a flat slab drawn as a collar |
| The zone's ridge | rows of flat crystal teeth in 2 px blocks |
| The near layer | tendrils that end in a level cut, 74 px over the foot of the view |

## Fix

- **The stalk is painted, and is the room's landmark**: 92 px thick, rooted on the floor, parted in two limbs round the core.
- **Six wounds burn in it, one for each vein**, and go dark as the veins are cut.
- **The whole zone stands before the inside of a flower**: stamens, an arch of vessels, a seed head and a drift of fallen petals, with dark vessels nearer.
- **No layer ends above the foot of a tall room.** The cut was in every room over 52 tiles tall, in four zones.
- **The code that drew the crystal ridge, the collars and the old stalk is gone.**

No layout, vein, beam, timing or number changed.

Before (left) and after: `shots/pass-851-veins.png`.

## PixelLab

450 generations, all from the subscription: eighteen pictures at 25 each. Eleven are used, and seven were replaced:

- the two pictures of near vessels, which came back as ringed worms;
- the collars, which came back as knotted rope;
- the bed and the stamens;
- the arch, asked for again taller so its legs reach the petals;
- a split seed pod, replaced by a round seed head.

What worked: say what a part is grown of ("twisted of three smooth strands like old vine"), and what it is not ("no rope, no braid").

## Tests

- New: `test_no_layer_ends_above_the_foot_of_a_tall_room`, `test_the_veins_have_no_far_light_to_mistake_for_a_vein`, `test_bloom_stalk_tells_shelves_its_own_reach`, `test_the_evercrown_stands_before_the_inside_of_its_flower`, `test_no_vessel_of_the_evercrown_ends_in_a_level_cut` and `test_the_shipped_evercrown_backdrops_and_stalk_are_fresh`. Three of the stalk's tests are rewritten for the painted one.
- Removed with the code they tested: the crystal masses, the leaning shard and the two on the drawn tendrils.
- Mutation checks: the old ridge, near vessels too bright, a vessel cut level, a stale picture, layers at their own pace in a shaft, the seed head in the shaft, a wound split between two veins and a thinner reach each fail. A ridge with no petals passed at first. The check on the petals was added for it.

The result of the local suite is in the pull request.

## Bible

New 12.276; pointers from 12.59, 12.124, 12.166 and 12.186.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The last zone has a painted backdrop at the sprites' grain. The stepped vaults remain. |
| Bosses | 10 | 99 | The core's health is the largest thing in its room. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Backdrops in coarser pixels than the sprites (the Spires, Vorrhallow): repaint them as cut-outs at the canvas's own grain, as here and in 12.272.
- Stair-stepped vaults (the Smelter, the Flooded Hall, the Fallen Bridge, the kennels, the Roost, Hearthroot's streets): broken masonry several tiles wide.
- The struck foe's tones read as noise, and the crescent and shards hide its recoil.
- Skyrend's dive: no island behind her lane, brighter talons and landing mark.
- The Evercrown's shelves are one stock shelf: uneven ends, grown from the zone's own flesh.
