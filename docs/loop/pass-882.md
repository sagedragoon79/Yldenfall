# Pass 882 (art pass): a warning has no body

**Why this pass.** First in the pass 881 grade, and its weakest frame: the Heart's "solid thorns and spikes look already harmful" (read as a warning at 62%). There were no new notes from Sean.

## Audit

| What | Before |
| --- | --- |
| The Heart's warning | Roots of solid earth. Its body hid all but their gold points, so it looked like a crown of thorns |
| The ends of its ground mark | A shard of glass at each end |
| The floor's spikes to come | Plumes of dark earth in the spike's own shape |

## Fix

- **The Heart's warning is broken strokes of gold**, pointed out from the eye, over its torn flesh and behind the hero. The last stroke of each file ends on the edge of the blow.
- **The light goes out along them** and gets to the edge as the burst goes off.
- **No glass stands on the ground's mark.** The split in the floor shows how wide the blow is.
- **A spike to come is four rising strokes** with air between them. This is every spike from a floor: the Heart's wave, the avatar's rain, Thane Vorrund's burst and the Crystal Dwarf's line.

No damage, reach, tell time, hitbox or sound changed. Before (left) and after: `shots/pass-882-strokes-not-thorns.png`.

## PixelLab

None spent. A shader and `TellStuff` draw all of it.

## Tests

- New: `test_the_bursts_warning_has_no_body` and `test_a_spike_to_come_is_broken_strokes_that_rise`. They replace the two tests for earth (12.299, 12.300).
- Changed: the tests for the burst's reach and light, and for a spike's outline, read the strokes. The warning is now over the Heart and behind the hero.
- Mutation checks, made together in one run: strokes that touch, strokes that fill the edge, a dark that comes late, light that cuts a stroke, a spike's stroke that runs into the next, and a warning under the Heart. All five tests that read them fail, and the restored files pass.

The result of the local suite is in the pull request.

## Bible

New 12.307. 12.299, 12.300 and 12.305 point to it, and the guardian briefs follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A spike to come can't be taken for a spike. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Everbloom, the Warden and the king warn in one way. |
| Bosses | 10 | 99 | The Heart's warning shows past its own body. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Heart's empty arena: light it from the flowers above, and let roots reach into it. A larger Heart waits for Sean's OK on its base.
- Skyrend's gold strokes: longer and thinner, so they don't look thrown.
- The Clockwork Alpha's charge: sparks at the paws, and a brighter leading edge.
- The Windward Climb's wood: less saturation, softer cracks (`barkgen.py`).
- Amber Falls' platforms: vary their lengths and shapes.
