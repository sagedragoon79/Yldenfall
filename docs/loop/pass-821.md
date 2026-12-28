# Pass 821: the Clockwork Alpha belongs to his den, and his weight shows

**Why this pass.** No note from Sean. It is the top of the queue: the grades of passes 819 and 820 read him as flat, saturated orange, and his gallop and his pounce as weightless.

## Audit

Eight states in Alpha's Den, before and after: `shots/pass-821-alpha.png`.

| What | Before |
| --- | --- |
| Brass | the loudest color in a blue and violet room, one orange from ears to paws |
| Gallop | no dust, no trail |
| Pounce | no trail; he lands with no dust, sound or shake |

## Fix

- **Light**: gamma 1.4 (from 1.2), saturation 1.0 (from 1.15), and 0.45 of the room's light cast on him (from 0.25).
- **Dust** on the four frames of the gallop where paws land, where he leaps from, and as he skids. A cloud rolls both ways where he lands, with a
  heavy blow and a small shake.
- **A trail**: `FoeGhost`, his own dim frame and key, 0.2 s long, at a run and in a leap.

Tried and changed by eye: a lower saturation (0.8) left him grey-green, with no brass. The first dust was too small and too pale. Fading clods showed
their rims, so they are solid and shrink.

No damage, tell, speed or box changed. No generations spent.

## Tests

- New: `test_the_alphas_weight_shows`, `test_a_great_paws_dust_swells_and_shrinks_away`, `test_the_alphas_brass_belongs_to_his_den`.
- Mutation checks: dust on one footfall of four, a cloud under the hind paws, a trail that fades in stopped time, a cloud thrown to one side, and the
  old light each fail a test.

The result of the full local suite is in the pull request.

## Bible

12.240.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Alpha is lit by his room. |
| Bosses | 10 | 99 | His run and his landing have weight. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | His landing is heard. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rooms that read as tile layouts: Sky Steps' eight alike slabs, the Threshold's even pillars.
- The Boughs' bark, quieter beyond a tile from the edge, and the held shield, drawn side on.
- Skyrend's dive: a stronger wind-up, and the dust and trail of 12.240.
- The Everbloom avatar's base, for Sean's approval.
