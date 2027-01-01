# Pass 868: Thane Vorrund in three masses of value

**Why this pass.** No note from Sean, here or on the remote workbench. The Heart's body, first on the pass 867 grade's list, waits for his pick of the core's base. Second, and the first that needs no approval: the cracked Thane Vorrund, whose "crystals, beard, robe and axe merge into noise".

## Audit

| Part of him | Before, in his hall |
| --- | --- |
| His glass, in both phases | raw magenta over every facet, lifted further by the room's accent |
| The cracked king's beard, fists and robe | the same magenta in veins, knuckles and cracks |
| His robe | taken by the room's fill to the gray of his beard |
| His light | the one painted guardian with no key in `FoeLight.GUARDIANS` |

## Fix

- **`tools/art/thane_steps.py` puts both kings on one set of steps** as their strips are packed: a light head and steel, gold and teal under it, and glass the darkest of all.
- **Magenta is kept for the ends of his shards and for his eye.** The fists are plum with gold cuffs, and the veins and cracks are dull.
- **He has a guardian's key**, so the room no longer washes his robe and glass to one gray.

His outline, facets, clips, damage, reach, and timing are the same. Before (top) and after: `shots/pass-868-three-masses.png`.

The raw clips aren't touched. About 30 pixels a frame differ at his edge in the packed sheet, because the importer weighs an edge pixel by its color.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_guardian_light.gd`: `test_the_king_is_three_masses_in_his_hall`.
- New in `tools/art/test_tilegen.py`: `test_both_thanes_stand_on_one_set_of_steps`.
- Updated: `test_the_room_lights_the_painted_guardians` lists him. `test_each_foe_keeps_one_colour_of_its_own` now states what a foe with a share of the sink should look like, since he is the first with both that and an accent. It also asks less lift in value of his accent (0.04, as for foes lit on their own sheets), because the ends of his glass are painted light.
- Mutation checks: no steps, glass lit from its root, no eye, no key, and the old sheets. Each fails a new test. The key's check was added after a paler key passed the first version of the test.

The result of the local suite is in the pull request.

## Bible

New 12.293, which 8.7 points to. The king's guardian brief says what he looks like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The king is one figure in both phases. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The dwarf king statues behind the throne hall and the Flooded Hall, in pixels as fine as what stands before them.
- Foes vanish in the Threshold: a darker backdrop behind the walkway.
- The Warden's four crests, lit in order from him outward.
