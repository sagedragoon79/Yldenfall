# Pass 861: the wave's warning is not water

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 860 grade's weakest frame is the Heart's body, which waits for his pick of the core's base. Its next defect that needs no approval: the curtain that warns of the Drowned Warden's wave "looks so much like real water that it could be a wave already landing". The second wave of his third phase had no mark at all.

## Audit

| What a player needs | Before |
| --- | --- |
| To tell the warning from the wave | every pixel under the crest was tinted, in the wave's own colors, and dense by the end |
| To know a second wave is coming | nothing: it rose 0.6 s after the first, from the far side |
| Where the second one starts | nothing, and the Warden doesn't stand there |

## Fix

- **Open air under the crest.** The crest keeps its height and brightness. Under it, 1.6 to 3.6% of the room is inked, against all of it before.
- **The time left is a line of flecks** that climbs from the water to the crest. Each fleck is a streak thrown the way the wave goes.
- **The second wave is marked** from the moment the first is raised, 0.6 s ahead: the same foam, crest and dive line along its whole run, and a splash where it will rise.
- **A stagger takes the mark away** with the wave it calls off.

The second wave's side used to be chosen as it was raised. It is now chosen as its mark goes up, 0.6 s sooner. Damage, reach and the wait between the waves are the same.

Before (top left) and after (top right), and the second wave's mark: `shots/pass-861-warden-waves.png`.

In the first draft, the line of flecks slid up behind the crest at the last step and was lost, so the tell ended emptier than it had been. `test_the_waves_veil_shows_its_height_at_once` caught it, and the line now stops under the crest.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_warden_arena.gd`: `test_the_waves_veil_is_never_taken_for_the_wave`, `test_the_second_wave_comes_the_way_it_was_marked` (from both ends, with the hero crossing the pool after the mark is set) and `test_no_mark_stands_for_a_wave_that_will_not_come`.
- Mutation checks: a wave from another side than its mark, one raised at the Warden, the first wave's run left standing, a mark in every phase, a mark that outlives a stagger, and a warning of 0.2 s. Each failed its own test. The run left standing passed at first, so the test now names the end of the pool. The old curtain breaks the new limit of 8% inked in every row.

The result of the local suite is in the pull request.

## Bible

New 12.286; 8.10 and 12.285 point to it. The Warden's guardian brief says what both tells look like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The wave's warning can't be taken for the wave, and the second wave is told. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- Struck foes: the Boughs' knight merges with its cream sapwood shards, and the Smelter's dwarf is one tan value.
- Foes lost in like-valued rooms (the Flooded Hall, the Threshold): a quieter backdrop behind the lane.
- The Sky Steps' orange thorns: connected bramble pieces, less saturated.
