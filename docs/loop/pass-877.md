# Pass 877 (art pass): the heart is the eye torn loose, and the Tree's root is a root

**Why this pass.** First in the queue: what was left of Sean's note on the Everbloom core base, "the Heart's body and the Tree's root, which were waiting on this pick, can follow it."

## Audit

| What | Before |
| --- | --- |
| The Heart's body | A flat ball with a dot for an eye and nine straight spikes: "belongs to another game", the weakest frame of the last grades |
| The roots on it | Two brown tubes that made a wheel's rim |
| The lashing root | Ten straight strokes with a green dot |
| The burst's tell | Hero, afterimage and shell in one spot: "one knot" |

## Fix

- **The Heart is the core's own eye**, with its vessels torn off to points and its light guttering as it is cut. In the story it is the same creature.
- **Its lids are its tell.** They narrow for a beam and a wave, and are forced wide for the whole of the burst's tell.
- **The Tree's roots are painted bark.** One slides up out of a green split and drags the Heart down. Others spring up over it, and never cross the crystal.
- **The burst's ring is whole.** All that is held stands inside it, and the dash's ghost is not drawn over a warning.

No damage, reach, tell time, hitbox or beam origin changed. Before (left) and after: `shots/pass-877-the-heart.png`.

## Waiting for Sean

`shots/everbloom-heart-base-for-approval.png`: a larger Heart with a face, a maw of bark fangs under the eye. It is a base only. Nothing is animated from it until he approves it, and the Heart above uses only parts he has approved.

## PixelLab

36 generations, from the subscription, no credits: the grip, the tall root, and two takes of the base with a face at 9 each. The first face grinned, so it was asked for again.

## Tests

- `tests/test_everbloom_heart_art.gd` is new: the palette, the torn vessels, the beam's eye, the roots clear of the crystal and the burst's ring, the lids through each tell, the grip on the floor, the root out of the floor, and the ghost in a warning.
- New in `tools/art/test_tilegen.py`: `test_the_shipped_heart_is_fresh`.
- The ring's test failed on the first art: 393 pixels of root and vessel lay over it. The art was changed, not the test.
- Mutation checks: a burst that doesn't widen the eye, roots that wind in the air, a body off its eye, a root that floats, and a ghost that stays. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.302. 12.301 and the guardian brief point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The Heart warns with its eye, and its burst's ring is clear. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The last guardian is painted in every form. |
| Bosses | 10 | 99 | The final fight is one creature from the Veins to its end. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Heart's face, if Sean approves its base.
- Skyrend's dive: her pale bent wing limbs read as legs (`skyrend_parts.py`).
- The sword's arc: a broken trailing edge and a near-white leading edge (`slashgen.py`).
- The Warden's waves should show which way they travel (`wavegen.py`).
- The Thorn Yard, "a test room": break the rectangle, one landmark.
