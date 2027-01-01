# Pass 869: the hero in front of the Heart, and a robe that stands off its hall

**Why this pass.** No note from Sean, here or on the remote workbench. First on the pass 868 grade's list is the Heart's body, which waits for his pick of the core's base. Second and third: the Heart "hides the hero at the moment of danger", and Thane Vorrund's robe "sinks into the blue backdrop".

## Audit

| What | Before |
| --- | --- |
| The Heart's layer | 1, over the hero, and 3 while a blow's flash plays |
| The hero cutting the bound Heart | only his raised sword arm shows |
| The king's robe in his hall | luma 0.23, on a wall of 0.24 |
| The robe's paint | ragged single pixels along every fold |

## Fix

- **The Heart hangs behind the hero**, with its root, its buds, and its burst's shell under its body. The ground's gold line and split stay over the floor.
- **The robe is three flat planes**, open cloth over the wall's value and folds under it, in a slightly greener teal.
- **The beard, hands, and steel are calmed** the same way, on five values.

No damage, reach, tell, or timing changed. Before (top) and after: `shots/pass-869-hero-in-front.png`. The moments are played live, so the hero's place differs a little between the two rows.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_heart_arena.gd`: `test_the_heart_never_hides_the_hero`.
- New in `tools/art/test_tilegen.py`: `test_the_thanes_robe_is_three_flat_planes`.
- Updated: `test_the_king_is_three_masses_in_his_hall` holds the open cloth over the wall and the folds under it. It asked for a head three times as light as the robe, and now asks for 1.7 times, because the robe is lighter by design. `test_the_ground_splits_out_to_the_marks_ends_as_the_burst_comes` names the mark's new layer.
- Mutation checks: the Heart back on layer 1, nothing put under its body, the old sheets, and the robe without calming. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.294. 12.293 points to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The hero is in sight through the Heart's whole opening. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The dwarf king statues behind the throne hall and the Flooded Hall, in pixels as fine as what stands before them.
- Foes vanish in the Threshold: a darker backdrop behind the walkway.
- The Warden's four crests, lit in order from him outward.
