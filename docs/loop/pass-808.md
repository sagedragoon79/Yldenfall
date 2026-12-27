# Pass 808: the Drowned Warden stands in his water, and his wave is one surge

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defect of the
pass 807 grade: the Warden's footing, his merged arms and torso, and his stamped wave. An app restart cut the pass off, and a second
run finished it.

## Audit

| What | Before |
| --- | --- |
| His feet | 26 px under the surface over a far deeper pool, drawn whole: they stood on nothing, one beside an island |
| His plate, shoulder and arms | one value, so an arm across his chest merged with it |
| His wave | a six-point polygon with a white line along it and five loose squares |

## Fix

- **He is lost in the deep** over the first 22 px under the surface, with foam and rings where he breaks it.
- **His breastplate is a step darker and cooler** than his arms, painted as his strips are packed.
- **The wave is a painted surge** of eight frames, laid in columns so its back follows the water and the steps it ran over.
- No timing, reach or damage changed. No PixelLab generations.
- Before and after: `shots/pass-808-warden-water.png`, the old above and the new below.

## Tests

- `tests/test_warden_arena.gd`, five new: the wave's picture is the box that hits; it is unbroken from tail to lip; its back lies on
  what it ran over, both ways; the Warden's feet are lost while his sign under the water is whole; his breast is a step behind his arms.
- Mutation checks: a tail that ignores the ground, a fade left on while he stalks, a fade too deep, a sheet out of place on its box,
  and the old sprite sheet each fail their test.
- `test_the_hospital_cures_poison_through_the_buttons` failed once in the suite. The flask pops at a random speed, and at the hardest
  one toward the hero he ran by before it could be taken. The test waits for it to land now; the game is unchanged.

The result of the full local suite is in the pull request.

## Bible

New 12.230.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The wave is at the hero's grain; the Boughs' leaves and the clouds are not yet. |
| Bosses | 10 | 99 | The Warden stands in his pool and his wave shows its reach; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The plaza's city: towers with a lit side and a shadow side, broken rooflines, haze between planes (`crag.py`).
- The Spires' distance: cooler and lighter, half the towers, purple kept for the decks.
- Skyrend's tell: one warning color for the strike zone.
- The plank over the Wellspring crosses the Warden's helm.
