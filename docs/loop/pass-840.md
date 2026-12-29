# Pass 840: the Three Mouths are painted, and carry the Ylden

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 839 grade names Hearthroot's plaza the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The headwall behind the fountain | flat, drawn in code in cool violet, beside painted houses in warm stone |
| Its height | 164 px, lower than the roofs beside it |
| Over the roofs | a wide empty sky, and nothing that rises into it |

## Fix

- **The wall is painted** (`SpringWall`, `tools/art/three_mouths.py`), 270 px tall, over every roof on the square.
- **The Ylden is carved on it**, and its roots run down to the three mouths.
- **The sap climbs as the springs return**: roots, then trunk and limbs, then green leaves. Each mouth still runs, and each sign still lights, for its own spring.
- **Its two lanterns light the room**, and the Stillstone holds them and the water.
- About 300 lines of drawing code are gone.

Found on the way: the first take had the right shapes in marks too coarse to stand beside the houses, so two finer ones were asked for. In lantern light the dry lime streaks were gold and read as water, so they are ash now.

PixelLab: 75 generations (subscription), three takes, one kept. No credits.

Before (above), dry, and with all three springs: `shots/pass-840-three-mouths.png`.

## Tests

- `tests/test_spring_wall.gd`: three tests that read the old wall's code are replaced by two that read the picture, and the springs' test follows the sap. The room's own tests are unchanged.
- New in `tools/art/test_tilegen.py`: the sheet is fresh, has no key on it, and its dry streaks don't glow.
- Mutation checks: a lantern and a niche moved aside, the wall sunk too deep, sap a spring early, water the Stillstone doesn't hold, and bright lime each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.263; a pointer from 12.58. `docs/art/zone-prompts.json` describes the wall as it is.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The first town's landmark matches its houses; its door frames are still drawn in code. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | The wall tells of the Tree and its three springs without words. |

## Next

- Hits with force: fewer chips over a foe while it pops, a broader tapered smear, visible recoil.
- The stone door frames of the towns, drawn in code beside painted houses.
- The Boughs' mid layer: painted boughs with finer leaves.
- Skyrend's fight: one saturated color for danger, a coiled dive, thinner rain in the tell.
- Large, low-contrast forms in empty masses (the Hornet Gallery, the Smelter, the Drowned Market).
- Small foes: 25 to 40% larger, one dominant shape. New bases need Sean's approval first.
