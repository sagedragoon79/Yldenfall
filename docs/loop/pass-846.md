# Pass 846: Vorrhallow stands before its kings, and a hit throws one spark

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 845 grade names the sword hit in Vorrhallow the weakest frame, and hits have been named by most grades since pass 830.

## Audit

| What | Before |
| --- | --- |
| The hall behind | three layers of pillars and round arches, all at one value |
| Stillglass behind | eighteen drawn growths in two layers, the brightest things in the frame |
| The struck foe | three tones cut pixel by pixel: a hound of 30 px became single pixels |
| Over the struck foe | the spark's spray and the chips off its body |
| Behind it | seven spikes in a wide fan, and a white streak |

## Fix

- **The hall of the dwarf kings** stands behind the whole zone: two colossi, one broken, over the drowned city.
- **Two broken pillars** stand near, each split by one growth of stillglass.
- **One large amber spark** goes the way of the blow, past the foe. The cut behind it is blue.
- **Nothing is drawn over the struck foe**, and its flash is cut in broad masses.
- **An old fault, fixed**: the flash's tones were read off a sheet's first cell, which for the Drowned Dwarf is a splash of 76 pixels.

No damage, reach or timing changed. No character's design changed, so no base waits on Sean.

The grade asked for a flat one-tone flash. It is not done: pass 838 replaced one because grades called it a pale blob. Broad masses are the middle way.

PixelLab: 100 generations (subscription, no credits). 50 were expected; the pillars came back too wide with their top lost, and two retakes cost 50 more. About 4,364 are left.

Before (above) and after: `shots/pass-846-dwarf-kings.png`. Hits, before (left) and after: `shots/pass-846-hits.png`.

## Tests

- New: `test_vorrhallow_stands_before_the_dwarf_kings`, `test_vorrhallows_glass_comes_to_a_point`, `test_a_pops_tones_fall_in_broad_masses`.
- Changed: the hit's tests ask for one large spark straight along the blow, a blue cut, and the spray and the chips under a struck foe. They asked for five spikes or more, and the spray and chips over it.
- Changed: the pop's cuts are checked on the pose a foe rests in, by the smoothed luma.
- Changed: Vorrhallow's ridge joins the Sunken Spring's as a hall that fills the view to its roof, and its three painted layers are held to be fresh.
- Removed, with the code they held: nine checks on the drawn stillglass and the arcades.
- Mutation checks: warm stone, pillars as pale as the kings, kings as dark as the city, back pillars to the roof, the old ridge kind and blunt shards each fail.

The result of the local suite is in the pull request.

## Bible

New 12.269; pointers from 12.51, 12.100, 12.115, 12.119, 12.120, 12.239, 12.252 and 12.261. `CLAUDE.md` and `docs/art/zone-prompts.json` follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A hit has one direction, and the struck foe is whole. |
| World and level design | 15 | 98 | Vorrhallow has its landmark behind every hall. |
| Art cohesion | 15 | 98 | Vorrhallow has a value plan; the Threshold's backdrop doesn't yet. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Stair-stepped ceilings (the Fallen Bridge, the Smelter, Vorrhallow, the Roost): large broken masonry drawn across several tiles.
- The Threshold's jagged backdrop, cruder than its bud.
- Skyrend's dive: a rim or an eye flare, and the dive's line marked.
- The Marsh Road: two clear layers of reeds and drowned trees.
- Busts for everyone who talks, in the dialogue box.
