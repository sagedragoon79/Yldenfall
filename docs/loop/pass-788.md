# Pass 788: Snapcrown painted, not plotted

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) still waits on PR 870, and three guardian bases already wait for Sean. The pass 785 grade's first
defect was Snapcrown, "flat fills and repeated circles" beside a painterly Durgan, and the queue's flaky test is its too.

## Fix

- **The head, petals, leaves, root and bud are painted** by `tools/art/snapcrown_parts.py`: a tortoiseshell bulb in
  profile with a horn beak, a browed eye and jaws on a hinge, in nine stages of opening. No PixelLab generations.
- **The stem, vine, runner and roots are lit tubes** (`Snapcrown._tube`) in place of rows of circles and bare lines.
- **The open jaws lie on the leaf.** The first capture showed the lower petals coming through the floor; they now stop
  at its surface, and show whole over a torn gap.
- Hitboxes, timings, reach and damage are unchanged.
- **Cost.** The first tubes were too slow. Rebuilt, the Bloom soak averages 1.79 ms a frame, against 2.07 ms
  with main's drawing on the same PC.
- **The flaky tell test.** The bite was driven from a fixed spot, but the fight could leave the hero out of its reach,
  and then Snapcrown whips. The test now stands the hero in reach and names the tell it must enter.
- Before and after: `shots/pass-788-snapcrown.png`. Judged in ten states: rest, bite, gape, vine tell, lash, crack, spit,
  brood, uprooted and dying.

## Tests

- `tests/test_snapcrown_art.gd`: the palette, whole cells and tones of every part; the jaws' stages; the petals at the leaf.
- Mutation checks: petals never cut, jaws stuck shut, and the hero out of the bite's reach each failed their test.

The result of the full local suite is in the pull request.

## Bible

New 12.210, and the look in 8.5. The style guide, the guardian brief and `CLAUDE.md` follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Snapcrown sits beside the painted cast; the townspeople and several backdrops are still flat. |
| Bosses | 10 | 99 | Snapcrown's jaws and wind-ups read as a creature's; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | One flaky test gone. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The pass 785 grade's lamps: hard rings of light that fall on no wall or figure.
- The townspeople, "flat pegs" beside the hero.
- No more guardian bases until Sean answers on the three that wait.
