# Pass 870: the Flooded Hall's foes stand clear of the water

**Why this pass.** No note from Sean, here or on the remote workbench. First on the pass 869 grade's list is the Heart's body, which waits for his pick of the core's base. Second: the Flooded Hall's foes "dissolve into the water, pale smudges at the waterline".

## Audit

| What | Before |
| --- | --- |
| The mere behind the walk, near water | luma 0.31, with bright dashes |
| The Crystal Dwarf's body over the waterline | luma 0.34 |
| The waterline across a wader | two bright rows, from side to side |
| The dwarf's wind-up | a flat pink disc floats off his fist |

The queue suggested keeping the tide's tint off him. The tide is already clear over a wader (12.134), so that was not the cause.

## Fix

- **The mere is deep near you and pale far off.** The deep part is as tall as a foe, and no dash of light lies on it.
- **The waterline is bright at a wader's sides** and one thin row between them.
- **The pink disc is gone.** The gold glint on the fist and the swelling glow are the tell.

No damage, reach, or timing changed. Before (top, and bottom left) and after: `shots/pass-870-deep-water.png`. In the picture of the hit before, the hero is missing because he blinks after being struck.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_flooded_hall.gd`: `test_the_water_is_deep_behind_whoever_wades`.
- New in `tests/test_tide_wake.gd`: `test_the_waterline_does_not_cut_a_wader_in_two`.
- Removed from `test_the_flood_reaches_back_to_his_feet`: the check that the near water is twice as light as the hall's dark. The new rule is the opposite.
- Mutation checks: the old near tone, the dashes down to the floor, the old veil, and a bright line over the body. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.295. 12.134 and 12.270 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The king's landing figure: a fainter fill near the hero.
- Foes vanish in the Threshold: 12.295's rule on the backdrop behind the walkway.
- The dwarf king statues behind the throne hall and the Flooded Hall, in pixels as fine as what stands before them.
- The Warden's four crests, lit in order from him outward.
