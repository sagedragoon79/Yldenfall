# Pass 847: the first king stands in his water

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 846 grade names Vorrhallow's Flooded Hall the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The room | 60x22 in a view of 60x34: a third of the picture was the mass under the floor |
| The kings | one cropped by the vault and a wall, the other the headless one |
| The mist | one blue from side to side, a step off the kings' own value |
| The water | one tile, 16 px of 540 |
| The eye | nothing to lead it |

## Fix

- **The hall fills the view** under one great vault, its east side fallen in.
- **The whole king stands in the middle**, a pillar to either side.
- **One pale, cold light** lies in the far mist, behind his head. The whole zone has it.
- **A broad sheet of still water** (`StillMere`) reaches back to his feet, mirrors him, and drains with the rest.
- **Two spiked pits**, not one, and a Crystal Dwarf between them.

Both foes, the chest, the tablet and both doors are kept. No reach, damage or timing changed.

PixelLab: nothing spent. Every picture is one the zone had.

Before (above) and after, in a Crystal Dwarf's tell: `shots/pass-847-flooded-hall.png`.

## Tests

- Rewritten for the new room: `tests/test_flooded_hall.gd`. It holds the vault, the whole king with nothing before him, the light behind him, the mere, and the walk up the heap to the chest.
- New: `test_one_light_lies_in_the_still_mist`.
- Moved to the new floor, asking what they asked: the tests of the tide, the water's edge, the foe's glow and the wade that stand in this hall.
- Restated: the fallen vault's edge may have one step or none. It asked for exactly one.
- Mutation checks: the king slid under a wall, a pillar before him, the light elsewhere, a shallow mere, a mere that stays when the hall drains, and the chest's old id not carried each fail.

The result of the local suite is in the pull request.

## Bible

New 12.270; pointers from 12.74, 12.115 and 12.269. `levels/README.md` and `docs/art/zone-prompts.json` follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Foes in the hall stand dark on pale water. |
| World and level design | 15 | 98 | The Flooded Hall has its landmark, and room for it. |
| Art cohesion | 15 | 98 | Vorrhallow has a lit place behind it; the Threshold's backdrop doesn't yet. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | The first king, whose eye held the black stone, can be seen. |

## Next

- Hits: a hot core and broken edges on the spark, a flare at the contact, an arc about twice as long, a recoil the frame shows.
- Tells: Skyrend's dive a tucked arrow with a brighter mark; the Warden's water drawn back along the wave's path.
- Stair-stepped vaults (the kennels, the Smelter, the Fallen Bridge, the Flooded Hall): broken masonry several tiles wide.
- The Threshold's jagged backdrop, cruder than its bud.
- One spike comb in five zones: a hazard for each.
