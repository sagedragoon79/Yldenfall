# Pass 864: the Heart's burst breaks outward

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 863 grade's weakest frame is the Heart's body, which waits for his pick of the core's base. Its next defect that needs no approval is the burst's ring: it could pass for a shield on the boss, and nothing shows how soon it fires.

## Audit

| What a player needs | Before |
| --- | --- |
| To take it for a threat | a smooth closed circle round a glow, which is what a ward looks like |
| To see how soon | a ring of light that the Heart's body hid for the first half of the tell |
| A last warning | the rim turned a shade paler |
| What it does to the ground | a still line |

## Fix

- **The edge is cut glass**: straight, uneven faces from corner to corner, closed and bright from the first frame.
- **Splinters are the clock.** They drive out of the Heart to every corner of the shell and arrive as it goes off.
- **The last fifth goes hot**, once: edge, splinters, and glass together.
- **The ground splits** from under the Heart out to both ends of the burst's mark.
- **The crystal seeds wear the same shell.**

Damage, reach, tell, and timing are the same. Before (top) and after: `shots/pass-864-burst-clock.png`.

The first cut had ten faces to the Heart's ball, and one of them ran 5 px inside the blast. Fourteen keep every face within 3 px.

The workbench's picture of the burst (`heart-burst-tell`) is now taken two thirds through the tell, like the core's beam, not 6 frames in.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_heart_arena.gd`: `test_the_bursts_splinters_come_out_of_what_bursts_and_arrive_as_it_goes_off` and `test_the_ground_splits_out_to_the_marks_ends_as_the_burst_comes`. The test of the closed edge now also holds how far a face may cut inside the blast.
- Mutation checks: too few faces, uneven corners, splinters that start at the edge, a start hidden by too big a body, no hot last beat, a split whole at once, a split past the mark, and a split never drawn. The last got past its test at first, so that check was tightened. Each now fails its own test.

The result of the local suite is in the pull request.

## Bible

New 12.289, which 8.9 and 12.284 point to. The Heart's guardian brief says what the tells look like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The seeds show their time too. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The last burst reads as a threat and says how soon. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- Thane Vorrund's leap tell reads as a chop: a deep crouch, and a faint arc to where he lands.
- The Threshold's foes sink into the floor: a darker backdrop behind the walkway.
- The Smelter's struck dwarf is bleached to one value.
