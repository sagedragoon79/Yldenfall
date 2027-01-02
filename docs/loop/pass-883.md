# Pass 883 (art pass): the Heart draws breath

**Why this pass.** First in the pass 882 grade, and its weakest frame: the Heart's "radiating spikes look like an explosion" (read as a warning at 70%), in an arena that is "flat, empty, and blurry". There were no new notes from Sean.

## Audit

| What | Before |
| --- | --- |
| The Heart's warning | Gold strokes that pointed out from its eye, the way the burst flies |
| Its arena | The zone's far vessels, seen through nothing, with no near thing behind the fight |
| The open flowers | Poured a thread of light and lit nothing round them |
| The ceiling | A ruled line, and square notches where a lamp keeps a cell bare |

## Fix

- **The warning draws in.** Each stroke comes to a point toward the eye and bends the one way, and the inner ones are drawn to it as the tell runs. The outer ones stand on the edge of the blow from the first frame.
- **Three bays.** Two painted stems hold up a vault of roots, and one bud hangs in each bay.
- **The flowers light their bays**: the air, the stems and the roots. A shut bud lets a little out. The light stands back while a blow is coming.
- **The ceiling's ruled edge is covered** by the roots.
- **No square notches.** A ragged roof thins out toward a lamp. This reaches every zone of bark, earth or crystal.

No damage, reach, tell time, hitbox, sound, floor or ledge changed. Before (left) and after: `shots/pass-883-drawn-in.png`.

## PixelLab

75 generations, three pictures at 25 each, all subscription. Each was kept at its first take.

## Tests

- New: `tests/test_heart_vault.gd` (four tests), `test_the_hearts_vault_is_whole_and_fresh` for the picture, `test_the_bursts_warning_draws_in_and_only_the_burst_flies_out` and `test_a_ragged_piece_is_never_cut_square_beside_a_lamp`.
- Changed: the tests for the burst's reach and light read the strokes the other way round.
- Mutation checks, made together in one run: light that runs outward, strokes that point outward, a vault hung too high, a bud counted in the wrong bay, light that reaches the next flower, and a roof cut square at a lamp. Every one of them fails a test, and the restored files pass.

The result of the local suite is in the pull request.

## Bible

New 12.308. 12.289 and 12.307 point to it, and the guardian brief follows.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A burst's warning and the burst are opposite movements. |
| World and level design | 15 | 98 | The last arena has a shape of its own. |
| Art cohesion | 15 | 98 | The Heart's chamber is built of the Veins' own flesh. |
| Bosses | 10 | 99 | The chamber lightens with each light freed. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Clockwork Alpha's charge: a bright leading edge and sparks at the paws.
- The dwarf kings: thinner, fainter outlines (`kings_hall.py`).
- Amber Falls: lift and desaturate the far roots.
- The Windward Climb's wood: softer cracks, fewer repeats (`barkgen.py`).
- A larger Heart waits for Sean's OK on its base.
