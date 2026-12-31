# Pass 859: the Heart's burst shows its whole edge

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 858 grade's weakest frame is the Heart's body, which waits for his pick of the core's base. Its next defect that needs no approval is the burst's tell: the danger radius is too faint, and the pale spikes on the floor compete with it.

## Audit

| What | Before |
| --- | --- |
| The edge of the blast | froze over in patches: a few splinters for most of the tell, never closed until the end |
| The time left | nothing measured it |
| The burst's first frame, which harms and which hit-stop holds | drawn at 70% of its reach |
| The ground mark | a row of near-white glass teeth, brighter than the edge |

## Fix

- **The rim is closed and bright from the first frame**, round the ball and along the ground, exactly as wide as the blast.
- **Light wells up inside to meet it.** When the shell is full, it bursts.
- **The burst stands at that edge from the frame that harms**, then tears open from the inside.
- **The ground mark keeps its line and width**, and loses the teeth between its ends.
- **The crystal seeds wear the same shell**, so they gain all of it.

No damage, reach, tell or timing changed. Before (top) and after: `shots/pass-859-burst-edge.png`.

The first rim had one even thickness and read as a ring drawn by a tool, so it is cut in facets.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_heart_arena.gd`: `test_the_bursts_edge_is_closed_and_bright_from_the_first_frame` and `test_the_ground_mark_leaves_the_eye_to_the_shell`. Headless games draw nothing, so the first reads the shader's own lines.
- Mutation checks: a thin rim, a rim with gaps, a faint rim, a shell open along the ground, light that starts at the edge, a burst short of the edge, tall glass at the mark's ends, and a mark as pale as the rim. Each failed its own test.

The result of the local suite is in the pull request.

## Bible

New 12.284, which changes the shell's tell in 12.282; 8.9 points to it. The guardian brief for the Heart says what its tells look like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The seeds show their whole reach at once. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The last burst says how far and how soon. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The swing's smear: a ragged, tapering trailing edge, and an arc that differs by combo step (`tools/art/slashgen.py`).
- The Drowned Warden's wave: water drawn back along the path it will run.
- Foes and the hero lost in dark rooms (the Threshold, the Flooded Hall, the Veins): a quieter backdrop behind the walking lane.
