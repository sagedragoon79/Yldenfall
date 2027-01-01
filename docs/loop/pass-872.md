# Pass 872: Thane Vorrund's hall goes quiet, and he lands as one clean shape

**Why this pass.** No note from Sean, here or on the remote workbench. First on the pass 871 grade's list is the Heart's body, which waits for his pick of the core's base. Second, the Threshold's small foes, need bases he approves. Third and fourth need nothing: the stopped flood is "the highest contrast" in both of Thane Vorrund's tells, and his landing figure is "a jagged scribble".

## Audit

| What | Before |
| --- | --- |
| The stopped flood | the lightest large thing in the hall, with white foam behind the floor's marks |
| The flood's splash, in the picture | luma 150, where its fall is 110 |
| The landing figure's edge | turns 878 times (918 when he is cracked), with every tooth of his cape and glass |
| Inside the figure | four tones of his own drawing |

## Fix

- **The window is hushed while he fights.** Its stone, water and light sink by about a third as he gets up. It is whole before the fight, and dry and whole after it.
- **The splash is dark**, luma 71, with its strands kept.
- **The landing king is drawn in a few long strokes** and not cut from his sheet: cape, crown, beard and axe, flat inside. His edge turns 612 and 486 times. He still covers 0.82 of the leap he was drawn over.

No damage, reach, tell or timing changed. Before (left) and after: `shots/pass-872-quiet-hall.png`.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_vorrund_arena.gd`: `test_the_window_is_hushed_while_he_fights`.
- New in `tools/art/test_tilegen.py`: `test_the_landing_thane_is_one_clean_shape` and `test_the_stopped_floods_splash_is_dark`.
- Mutation checks: a hush of a tenth, a king who never sets it, a figure cut from his sheet, a figure of the axe alone, and a splash at full light. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.297. 12.252 and 12.290 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | Both of Thane Vorrund's marked blows lead their frame. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The Flooded Hall's fight: less tide in front of the actors, a pool of light, and the Crystal Dwarf's own steel warmer (`FoeLight`).
- The Evercrown in one purple: a cooler, lighter far layer, and saturated violet only on what you can stand on.
- The Threshold: 12.295's rule on the backdrop behind the walkway.
- The Sky Steps' evenly stamped thorns: three or four varied clumps.
