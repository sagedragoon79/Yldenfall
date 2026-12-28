# Pass 818 (art pass 15): the Bark Knight Captain, animated and in his fight

**Why this pass.** Sean's note (2026-12-27) approves his base. He is the next guardian in the art order. The Clockwork Alpha, approved
the same day, is next.

## Audit

| What | Before |
| --- | --- |
| Drawing | flat blocks of code, 50 px tall, the last thing in the High Boughs in blocks |
| Lance | drawn at one height as he stood and at another as he struck |
| Plates | five brown rectangles on a pale one |
| Hitbox | 28 by 52, cut for that drawing |

## Fix

- **Twelve clips from the approved base**, on one sheet (`bark_captain`). Every move has a pose of its own.
- **The lance is a sprite of its own**, turned at his fist. Its thorn is drawn where the blow ends, and the bough you stand on is the one you see.
- **A lost plate bares the heartwood under it**, on that part of him, in every frame: 395 pieces, packed in one picture.
- **The thrust goes out at 36 px, where his arm is** (it was 26). That is head height, so a crouch now ducks it (bible 6.15), and he roots over you,
  open. Below half his health the vault still comes down on a crouched hero.
- **His box is what is seen of him.** The lunge is 72 px long, so while he is stretched out or open his body does not hurt to touch.
- **Changed by eye**: the zone's haze and the room's own green turned his bark olive. His sheet is painted redder by what the room takes
  away, as his knights' is, and he takes an eighth of the haze. In the Yard he is the brown of his base; on the sheet he is a little redder.

Every state looked at in the Thorn Yard, at 1x and 2x: `shots/bark-captain-in-the-fight.png`.

Seen and left: braced for the vault under a shelf, the thorn's glint lies over the shelf's edge.

## Cost

13 `animate_image_pixminimax` calls, 17 generations of the subscription, no credits. One was not used: a walk that only ever led with one leg.
The turn clip is in `art/cleanup/bark_captain/turn`, ready for Sean's cleanup.

## Tests

- `test_the_captain_is_drawn_from_his_sheet`, `test_the_captains_drawn_lance_is_the_blow`, `test_the_captains_lost_plates_show_his_heartwood`,
  `test_the_captains_box_is_what_is_seen_of_him`, `test_a_crouch_ducks_the_captains_thrust_but_not_his_vault` and
  `test_the_captains_bark_stays_brown_among_the_leaves`.
- Mutation checks: a lance through the floor, one drawn short of its blow, the old height, a lunge that hurts to touch, a kneeling box that stays
  tall, and the zone's whole haze each fail a test.

The result of the full local suite is in the pull request.

## Bible

Section 8, the Captain: how he is drawn, and the thrust's height. 6.15: the third blow a crouch ducks. The enemy style guide has step 1h. The guardian
brief is brought up to date. The workbench keeps fight frames of him and of the Matriarch.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A third blow to duck. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Captain is at the hero's pixel size. The Alpha and the avatar are not yet. |
| Bosses | 10 | 99 | His guard is read off his body. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Clockwork Alpha's clips (Sean's note).
- Hits: a broad tapered slash, a full white flash, a recoil pose, and no star over the contact point.
- The rock's tones where a swell ends, and the Evercrown's backdrop.
