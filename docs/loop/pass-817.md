# Pass 817 (art pass 14): the Marsh Hag Matriarch, animated and in her fight

**Why this pass.** Three notes from Sean (2026-12-27) approve the bases of the Matriarch, the Bark Knight Captain and the
Clockwork Alpha. She is the first of them in the art order. The other two are at the top of the queue.

## Audit

| What | Before |
| --- | --- |
| Drawing | flat blocks of code, 45 px tall, the last thing in the Haar in blocks |
| Poses | one pose for all moves: the staff 4 px higher for a hex or a call, a stick on the ground for the fumble |
| Sink | she went 12 px down and then vanished |
| Hitbox | 26 by 44, cut for that drawing |

## Fix

- **Twelve animations from the approved base**, on one sheet (`hag_matriarch`). Hex, call and sink each have a pose of their own.
- **The wisp is the tell.** Every frame marks it. It flares with the glint as she hexes or calls, and no tint lies on her.
- **She is seen to go under**, to rise, and to be taken by the bog when she is beaten.
- **Backing away, her steps run backward**, and her feet keep pace with the ground.
- **Her box is what is seen of her**: 38 by 70 standing, 50 by 46 on her knees, and it goes down with her into the bog. She is easier to
  reach mid-hex and takes more room. No timing, damage or health changed.
- **Changed by eye**: the glint's dark backing hid the wisp, so the wisp is drawn over it. Its glow was two flat discs and is graded now.
  The gold wash as she sank made her a cutout, so the bubbles are that move's only sign.

Every state looked at in her mire, at 1x: `shots/hag-matriarch-in-the-fight.png`.

Seen and left: she faces us on her knees, which the style guide allows for a figure that stays in place.

## Cost

12 `animate_image_pixminimax` calls, 15 generations of the subscription, no credits. Two were made to mend first takes: the hex's strike had
sparks painted in, and the grope held still. The turn clip is in `art/cleanup/hag_matriarch/turn`, ready for Sean's cleanup.

## Tests

- `test_the_matriarch_is_drawn_from_her_sheet`, `test_the_matriarchs_box_is_what_is_seen_of_her` and
  `test_the_beaten_matriarch_is_seen_to_go_under`.
- Mutation checks: a box that never changes, a death held on one frame, a walk run the wrong way, and a hex with no pose each fail a test.

The result of the full local suite is in the pull request.

## Bible

Section 8, the Matriarch: how she is drawn. The enemy style guide has step 1g. The guardian brief's note is rewritten.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Matriarch is at the hero's pixel size. The Captain, the Alpha and the avatar are not yet. |
| Bosses | 10 | 99 | Her three moves read by pose. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Bark Knight Captain's clips, then the Clockwork Alpha's (Sean's notes).
- Hits: a broad tapered slash, a full white flash, a recoil pose, and no star over the contact point.
- The rock's tones where a swell ends, and the Evercrown's backdrop.
