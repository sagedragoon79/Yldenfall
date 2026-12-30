# Pass 841: the Smelter is lit by its fires

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 840 grade names the Smelter the weakest frame. An app restart cut the pass off after its art and code were built; a second run finished it.

## Audit

| What | Before |
| --- | --- |
| The crucible | drawn in code, small in its vault, and it lights almost nothing |
| The room round it | one cold violet, thin girders, nothing in the midground |
| The second vault | no landmark |
| The Tower's ridge | a range of crags, inside a tower, in one flat value |

## Fix

- **The crucible is painted** (`Crucible`, `tools/art/smelter_hall.py`), at the hero's density, with its trough.
- **A great furnace burns behind it and fills it** (`GreatFurnace`). Its twin across the hall is cold.
- **The fires light the floor, the vault and whoever walks past**, and the Stillstone holds them.
- **The Tower's ridge is the dwarves' dead ironworks** in three planes (`works_range`), in every room that shows it.

PixelLab: 75 generations (subscription), three pictures, all kept. No credits.

Before (above, from pass 834) and after: `shots/pass-841-smelter.png`.

## Tests

- `tests/test_crucible.gd`: the tests that read the old drawing are replaced. The new ones check the chains, the unbroken falls, the light on the floor and the Stillstone.
- New in `tools/art/test_tilegen.py`: the ridge's three planes and its seam; the two sheets are fresh, have no key on them, and don't glow with the fire out.
- Mutation checks: a chain off the yoke, the spout's metal beside the pot, the pour ending over the trough, lights that reach 20 px, and a fire the Stillstone doesn't hold each fail a check.

The result of the local suite is in the pull request.

## Bible

New 12.264; pointers from 12.35 and 12.111. `docs/art/zone-prompts.json`, `levels/README.md` and `CLAUDE.md` name the new props and script.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Smelter's landmark lights its room; the rubble supports there are as they were. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | One furnace burns and one went out. |

## Next

- Painted landmarks before flat backdrops: the Threshold, Vorrhallow, the Warden's hall.
- Hits with force: a larger slash, directional sparks, a brief light on the ground.
- The stone door frames of the towns, drawn in code beside painted houses.
- Light sources that light nothing: the Marsh Road, the Hornet Gallery.
- Each zone's own hazard, where one white spike comb serves five zones.
- Small foes: 25 to 40% larger, one dominant shape. New bases need Sean's approval first.
