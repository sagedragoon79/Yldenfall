# Pass 850: Hearthroot lies under the Ylden's roots

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 849 grade names the Fountain Plaza the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The upper half | eleven rows of flat brown dusk under a stone vault |
| The light | shafts that start inside whole masonry |
| The vault's crown | banners and lamps a tile or two tall, 25 tiles up |
| The two great doors | drawn in code, a flat dark opening |
| The windows | dimmed by the haze with the walls; some roof tiles gilded by mistake |

## Fix

- **Two great roots of the Ylden stand over the far roofs**, with galleries, houses and lit windows on them, against one wide gap of dusk.
- **The dusk is amber**, and **lit windows keep their light** through the haze.
- **No shafts and no small hangings** under the vault, in the West Gate, the plaza, Market Row and the East Gate.
- **The Reeve's Hall and the temple have painted doors**, each its own, with lanterns that light the stone.

No layout, door, timing or number changed.

Before (left) and after: `shots/pass-850-fountain-plaza.png`.

## PixelLab

60 generations, all from the subscription: the two roots at 25 each and the doors at 10. All three first takes were kept.

## Found on the way

- **`tests/test_town_dressing.gd` had never run.** It was written with the towns (12.255) and left out of the runner's list. A filter that matched nothing reported "0 checks passed, 0 failed", which gave it away. It is listed now, and a new test holds every suite to the list.
- Run for the first time, it failed. Sylvarre's, Polesend's, Carillon's and Kettleforge's far rows were cut through a house where the layer repeats, and Sylvarre's near row through a tower. They meet themselves now. Its own check compared the seam with one column in 16; it reads every column now.
- It also found a flower tub in the plaza's ramp, a sap jar over Amberlee's pool and a smoke rack across the ferryman's door. Each is moved a tile.

## Tests

- New: `test_the_yldens_roots_stand_over_hearthroots_roofs`, `test_hearthroots_windows_are_its_light`, `test_the_shipped_hearthroot_streets_backdrop_is_fresh`, `test_the_shipped_hearth_doors_are_fresh_and_keyed`, `test_hearthroots_vault_lets_no_light_through`, `test_hearthroots_windows_and_dusk_are_its_light`, `test_the_plazas_two_doors_are_painted` and `test_every_suite_is_in_the_runners_list`.
- Mutation checks: no roots, no gap of sky, roots cut off under the vault, gilded roofs, dark windows, a stale picture, a street with its shafts, the plaza's hangings back, the haze over the windows, doors without their rooms, a lantern's light off its flame and a suite left off the list each fail.

The result of the local suite is in the pull request.

## Bible

New 12.275; a pointer from 12.263.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The first town a player sees stands under its own Tree. The vaults' stepped shoulders remain. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | A suite that never ran, runs. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The struck foe's three tones read as noise: try two tones and its ink outline, in broader masses.
- Backdrops in coarser pixels than the sprites (the Spires, Vorrhallow): repaint them as cut-outs at the canvas's own grain.
- Stair-stepped vaults (Hearthroot's streets, the kennels, the Smelter, the Fallen Bridge, the Flooded Hall, the Roost): broken masonry several tiles wide.
- The other towns' windows: keep them lit through the haze, as Hearthroot's are.
- Skyrend's dive: no island behind her lane, brighter talons and landing mark.
