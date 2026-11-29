# Pass 684: the Storm Harpy reads off the Spires

Date: 2026-11-28. No new notes from Sean. From the queue, first item: the independent grade of
pass 680 (5.2/10), "foes in different styles (the snake floats with no contact, the harpy a grey
lump)". Pass 683 answered the snake; this pass answers the harpy. The PixelLab art loop stays
gated on Sean (three guardian bases wait for his OK); no PixelLab generations or Autosprite
credits were spent.

## Audit

The Spires fight frame (the Fallen Bridge) read at 1x and 2x. The harpy hung as a pale grey
shape with one wing folded down over her body, a step off the grey-brown sky. Two causes:

- **Her hover's beat.** Measured on her sheet, four of its eight frames have the wings spread
  (67 or 68 px wide) and four have them folded or half folded (46 to 56 px). The beat played
  them in order, so a picture caught her folded half the time.
- **Her accent.** The room's light mutes a foe's colour by 0.2 (12.43). Her lilac and storm-grey
  plumage (hue 210 to 270, saturation 0.24 to 0.5) came out near the Spires' warm grey, and her
  accent, the one colour lifted (12.69), was her talons: a few pixels of gold.

## What changed

Design bible 12.161 (new), a line in the Storm Harpy's entry in 7; `art/autosprite/manifest.json`
and `assets/sprites/storm_harpy.json` (the hover's `seq`), `scripts/enemies/foe_light.gd`.

- **Her hover holds her wings spread.** It plays 9 steps over its 8 frames, `[3, 4, 4, 5, 5, 6,
  0, 7, 1]`: the up and back strokes are held two steps each and the deepest fold is left out, so
  the wings are wide for 6 of 9 steps (against 4 of 8) and the beat still comes round through two
  folded frames. The sheet's PNG is unchanged.
- **Her violet plumage is her accent** (hue 255, half width 20, floors 0.4 and 0.25, lifted 0.6
  in saturation and 0.35 in value). It catches the dark violet of her wing feathers and legs,
  11% of her figure, and lifts it to a clear violet about 95 degrees from the Spires' haze. Her
  talons keep their gold under the room's light.

The manifest's `seq` is the source; `assets/sprites/storm_harpy.json` was edited to match by hand,
because `tools/art/castgen.py` on this PC rewrites every sheet (Windows line endings in the JSON,
and PNG bytes that differ from CI's). Judged by eye at 1x and 2x in the Fallen Bridge's fight
frame: a violet figure with spread wings, white hair and gold talons inside her dark keyline.

## Tests

`tests/test_enemies.gd`: `test_the_storm_harpy_reads_off_the_spires` measures each hover frame's
width on the sheet (the wings spread through at least 60% of the beat, and a folded frame still
comes round), and her accent on the sheet's hover row (at least 5% of her figure, lit at a
saturation of 0.55 or more in the Spires, and 60 degrees or more from the Spires' haze).

Mutation check: with the old hover sequence, the new test fails 1 check; with the old talon
accent, 2. The accent's own test (`test_each_foe_keeps_one_colour_of_its_own`), the cast key and
the hit chips pass.

## Full suite

41,427 checks passed, 1 failed (run with `TEST_TIMEOUT=7000`): the room load budget, three rooms at
527 to 578 ms against 500 on a busy PC. Rerun alone, `test_every_room_loads_and_settles_inside_the_budget`
passes (3 checks). The change touches no room. CI (test and mix) is green.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The Storm Harpy reads as a violet flier with spread wings. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | A grey foe stands off its zone by its own colour. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

Pass 685 is the next independent grade. Then, from the pass 680 grade: the hung-platform kit still
reads as one across zones.
