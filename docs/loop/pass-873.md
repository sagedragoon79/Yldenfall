# Pass 873: the Crystal Dwarf wears rust, and his warning throws light

**Why this pass.** No note from Sean, here or on the remote workbench. First on the pass 872 grade's list is the Flooded Hall's fight, lost in its room: "tiny, blue-gray on blue-gray", with the spikes' marks "the slowest read".

## Audit

| What | Before |
| --- | --- |
| The Crystal Dwarf in his hall's light, glass left out | red 0.30, blue 0.43: the water's own hue |
| Warm pixels on him | 16 of 7,681 |
| The deep water behind a figure | 40 px, where the hero stands 60 px to the hair |
| A spike's mark | a thin gold line that lights nothing |

## Fix

- **He wears rust and bronze.** His cloth is rust red and his steel pale bronze (red 0.43, blue 0.36). His glass and outline are untouched. The paint is a step in the importer, so every state of his agrees.
- **The deep water is 60 px tall**, and the mere 88, so its pale shore stays as deep as it was.
- **A pool of cool light lies on the walk** between the two pits.
- **A spike to come throws a faint gold light** on the dark behind it, and the light climbs as the time runs out. The avatar's, the Heart's and Thane Vorrund's spikes have it too.

No damage, reach, tell or timing changed. Before (top) and after: `shots/pass-873-rust-dwarf.png`.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_flooded_hall.gd`: `test_the_fight_stands_warm_before_deep_water_in_a_pool_of_light`.
- New in `tests/test_tell_glint.gd`: `test_a_spike_to_comes_gold_lights_the_dark_behind_it`.
- New in `tools/art/test_tilegen.py`: `test_the_crystal_dwarf_wears_rust_and_bronze`.
- Mutation checks: the old teal sheet, deep water at 40 px, no pool, a halo at 0.6, a halo that never climbs, and a halo over the line. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.298. 12.270, 12.291, 12.295 and the foe table (7) point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The spikes' line reads as one lit strip. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The Thorn Yard, "a flat box room": break the rectangle, one large landmark, a shaft of light.
- Thane Vorrund's throne dims while he gathers his leap, as his window does (12.297).
- The Threshold: 12.295's rule on the backdrop behind the walkway.
- The Sky Steps' evenly stamped thorns: three or four varied clumps.
