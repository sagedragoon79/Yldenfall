# Pass 860: the wave's tell stands as high as the wave

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 859 grade's weakest frame is the Heart's body, which waits for his pick of the core's base. Its next defect that needs no approval is the Drowned Warden's wave: the foam line "reads as ordinary surf".

## Audit

| What a player needs | Before |
| --- | --- |
| Where it runs | a low line of foam along the ground, like frost on the stone in a still |
| How high it is | not shown: the mark is under 10 px, the wave is 40 |
| Which way it goes | only by the foam's drift |
| How deep a dive must go | not shown |
| Where it ends | a splash 17 px tall |

## Fix

- **A curtain of spray stands along the whole run**, behind the hero and the Warden. Its bright, torn crest is exactly as high as the wave from the tell's first frame.
- **It fills from the water up**, and is full as the wave is raised.
- **Its lips and spray lean and run the way the wave will go**, at the wave's speed. Over a step the crest slants as the wave climbs.
- **A pale line under open water** lies at the depth where a dive is safe.
- **The splash at the wall** is as tall as the wave.

No damage, reach, tell or timing changed. Before (left) and after: `shots/pass-860-warden-wave.png`.

The first curtain had a smooth fill and read as panes of ice, so the spray is broken into steps, streaks and drops.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_warden_arena.gd`: `test_the_waves_veil_shows_its_height_at_once`, `test_the_waves_veil_stands_where_the_wave_will_run` (a real wave is run beside it, both ways) and `test_the_waves_veil_stands_behind_the_hero`.
- Mutation checks: a veil that doesn't climb, one in front of the hero, a dive line over stone, a short crest, a faint crest, a crest that comes late, and spray that never fills. Each failed its own test.

The result of the local suite is in the pull request.

## Bible

New 12.285; 8.10 and 12.231 point to it. The Warden's guardian brief says what the tell looks like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The wave shows its path, height, direction and the way under. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- Struck foes: the Boughs' knight merges with its cream sapwood shards, and the Smelter's dwarf is one tan value.
- The second wave of the Warden's third phase, which comes with no mark.
- The swing's smear: a ragged, tapering trailing edge, and an arc that differs by combo step (`tools/art/slashgen.py`).
