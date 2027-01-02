# Pass 881 (art pass): no water before the wave

**Why this pass.** First in the pass 880 grade: the Drowned Warden's waves "read as both warning and live" (60%). There were no new notes from Sean.

## Audit

| What | Before |
| --- | --- |
| The waves to come | Filled with dark water, with ribs down the face and a crest of foam |
| The run along the ground | Bright cyan foam, unbroken and moving, over every step: what a live wave looks like |
| The spray at its end | White and cyan |

## Fix

- **The waves to come are broken strokes of gold** over darkened air, each pointed the way the water will go. They light from the tail to the lip.
- **The run is the same strokes**, low along the ground and up each step's face.
- **The spray marked at the end is gold**, and so is the one where a second wave will rise.
- **The wave is unchanged**, and is now the only water over the pool.

No damage, reach, tell time, hitbox or sound changed. Before (left) and after: `shots/pass-881-strokes-and-water.png`.

## PixelLab

None spent. `tools/art/wavegen.py` draws all of it.

## Tests

- New: `test_the_waves_warning_is_broken_and_the_wave_is_whole`.
- Replaced: `test_the_waves_mark_is_unbroken_foam_that_grows` is now `test_the_waves_mark_is_broken_gold_that_brightens`.
- Changed: `test_the_waves_warning_is_gold_and_water_is_not` also reads the run and the spray. The fall has to be a quarter heavier than the swell, where it was half again, because strokes carry less than foam did.
- Mutation checks, made together in one run: filled waves, an unbroken run, a cyan climb, and a cyan spray. The tests that read them fail, and the restored files pass.

The result of the local suite is in the pull request.

## Bible

New 12.306. 12.231, 12.288 and 12.300 point to it, and the guardian briefs follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The wave's warning has no water in it. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Warden warns the way the Everbloom does. |
| Bosses | 10 | 99 | The run shows which way the wave goes. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Heart's face, if Sean approves its base. Without it, light the floor around the Heart.
- The Flooded Hall: darker water behind the fighters, and a clear owner for the spike.
- One flat, broken ground mark for every warning: the beam's glass and Skyrend's claws look like real spikes (`TellStuff`, `TellMark`).
- The Thorn Yard: break the rectangle, vary the platforms, one landmark.
- Skyrend's wings: feather the pale arms, and darken the far wing (`skyrend_parts.py`).
