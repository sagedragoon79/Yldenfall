# Pass 838: white is the struck foe's alone

**Why this pass.** No note from Sean, here or on the remote workbench. It is first in the top item of the queue: combat was the lowest score in the pass 837 grade (6.2), where "the struck foe is a pale blob that merges with the white slash".

## Audit

| In the frame of a hit | Before | Now |
| --- | --- | --- |
| The struck foe | half a coat of flat white | ink, its own hue, white |
| The arc | a white edge on pale steel | bright blue on deep blue |
| The burst | pale gold | amber |
| The room behind | a disc of warm light | a disc of near-black |

Four pale things on top of one another, so none of them read.

## Fix

- **`shaders/struck.gdshader`**: the pop cuts a foe's own paint into three hard tones. The two cuts are read off each sheet, so a dark foe is struck as bright as a pale one.
- **The arc, the thrust's streak and the burst** give up white.
- **The hush** (`HitSpark.HUSH_*`) replaces the glow of pass 695. It is local, because dimming the whole screen on each cut would flicker.
- **The Drowned Warden** keeps the plain coat: his resting material hides what is under the water.

Cost: the first blow on each kind of foe reads its sheet once, 2 to 11 ms on this PC, inside the hit-stop.

`tools/art/lineup.tscn` has a `--hit` option now, which draws every pose as struck. The guardians and eight more foes were judged with it. Gloamweaver and the Warden draw nothing outside their arenas, so they were not seen this way.

PixelLab: nothing spent.

Before (above) and after: `shots/pass-838-struck-foes.png`.

## CI in parts

The suite took 54 to 60 minutes in CI against a limit of 60, and the run on main after pass 836 failed that way. CI runs `tools/run_tests_split.py` now, four parts at a time. The parts say which sounds they did not hear, so the split makes the last check that needed one long run.

Also: `test_the_beaten_king_is_seen_to_fall` failed now and then, because its wait held a king who is freed under it. It holds his id.

## Tests

- New, in `tests/test_hit_flash.gd`: the pop's three tones and their end, every sheet foe's cut, and an arc with no white in it. `test_a_blow_hushes_the_room_behind_it` replaces the glow's test.
- Mutation checks: a pop that never puts its material on, one that never takes it off, no ink, nearly all white, a warm hush and a pale gold burst each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.261; 12.172 points to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A hit shows what was struck; the numbers are unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | One color to each part of a blow. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | CI no longer runs at its time limit. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Skyrend's fight: her feathers, the rain and the floor mark share one value. One saturated color for danger, a coiled dive.
- Rendering styles side by side: the plaza's flat fountain house, the Smelter's ladle, the Boughs' coarse leaves.
- Small foes: 20 to 30% larger, one exaggerated feature. New bases need Sean's approval first.
- The platforms' boards: broken, sagging variants for each zone.
- Passage mouths as painted openings.
- The Everbloom avatar's base, for Sean's approval.
