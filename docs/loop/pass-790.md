# Pass 790: the townspeople redrawn

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) still waits on PR 870, and three guardian bases already wait for Sean. Next in line was the pass 785
grade's complaint about the townspeople: "flat pegs" beside the hero.

## Fix

- **All 58 redrawn in code** (`tools/art/townsfolk.py`) at the hero's 2x density, with bodies, clothes in folds, hands,
  and faces. They were one bell-shaped gown, recolored.
- **Dressed for their work.** Each `look` in `data/npcs.json` now names a garb, a hairstyle, a stance, and a tool of the
  trade. No two people share an outline.
- **Colors by hue.** Pale cloth and white beards no longer turn pink, and the shop portraits use the same ramps.
- They breathe without sliding their boots, and blink, each at their own time.
- Before and after: `shots/pass-790-townspeople.png`. Looked at in seven rooms across five towns. No PixelLab generations.

## Tests

- `tests/test_townsfolk.gd`: density, valid looks, feet on the ground, nothing cut off by the cell, an outline each, the
  same clothes once glad, and the breath and the blink. On its first run it caught the dwarves' boots and a shovel a
  pixel or two underground, and the ferryman's pole cut off by the cell.
- Mutation checks: boots below the ground, no blink, one figure for everyone, and half the density. Each fails its test.

The result of the full local suite is in the pull request.

## Bible

New 12.212.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The people match the hero and the house fronts; several backdrops and the small foes are still flat. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The small foes that "lack threat" (the Source Hall's knight is one teal tone).
- The first defects of the grade taken after this pass.
- No more guardian bases until Sean answers on the three that wait.
