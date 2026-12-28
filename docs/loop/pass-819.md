# Pass 819 (art pass 16): the Clockwork Alpha, animated and in his fight

**Why this pass.** Sean's note (2026-12-27) approves his base. He is the next guardian in the art order.

## Audit

| What | Before |
| --- | --- |
| Drawing | flat blocks of code, 45 px tall, the last mini-boss in blocks |
| Key | a rectangle that changed width between two sizes |
| Tells | three pixels of crouch and a light on the eye |
| Hitbox | 44 by 30, cut for that drawing |

## Fix

- **Fifteen poses from twelve clips of the approved base**, on one sheet (`clockwork_alpha`).
- **The king's key turns.** It is cut off the base and turned in the socket on his back, in twelve steps. It spins up in every tell,
  stops when his spring jams, stops with the Stillstone, and runs down as he dies. Thrown on his back, he lies on it.
- **His nose stops at the wall.** He is 48 to 66 px long in front of his middle, and would have run into the masonry.
- **His box is his body** (64 by 56 on his feet), and open he does not hurt to touch.
- **The pounce is flatter.** Measured at his new size, no jump cleared the old leap: 260 px/s up lifted his jaws over the top of a full jump.
  At 200, a jump in the middle of the tell clears it. The charge can be jumped over a span of at least 12 frames. The tells, the damage and
  his health are unchanged.
- **Cogs**: real ones, that fly out of him as he jams and lie where they fall.
- **Changed by eye**: the zone's haze and fill took his brass to one flat tan. He has a light of his own now, as the painted guardians have.

Every state looked at in Alpha's Den: `shots/clockwork-alpha-in-the-fight.png`.

## Cost

12 `animate_image_pixminimax` calls, 19 generations of the subscription, no credits. Every clip was used on its first take.
The turn clip is in `art/cleanup/clockwork_alpha/turn`, ready for Sean's cleanup.

## Tests

- `test_the_alpha_is_drawn_from_its_sheet`, `test_the_alphas_key_turns_with_its_spring`, `test_the_alphas_box_is_what_is_seen_of_it`,
  `test_the_alphas_nose_stops_at_the_wall` and `test_a_jump_clears_the_alphas_charge_and_its_pounce`.
- Mutation checks: the old leap, a key that spins no faster in a tell, a nose no longer than his box, an open hound that hurts to touch, and a key
  turned out of its socket each fail a test.

The result of the full local suite is in the pull request.

## Bible

Section 8, the Alpha: how it is drawn, its boxes and its leap. 13.7: which guardians went to clips. The enemy style guide has step 1i. The guardian
brief is brought up to date. The workbench keeps two fight frames of him, and the Matriarch's frame no longer cuts her off.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Every mini-boss is at the hero's pixel size. The Everbloom's avatar is not yet. |
| Bosses | 10 | 99 | The key warns of every blow. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Hits: a broad tapered slash, a full white flash, a recoil pose, and no star over the contact point.
- The Boughs' bark, quieter beyond a tile from the edge, and the held shield, drawn side on.
- The Everbloom avatar's base, for Sean's approval.
