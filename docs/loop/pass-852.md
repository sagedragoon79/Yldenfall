# Pass 852: the core's beam is light, and ends where it lands

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 851 grade names the core's beam tell the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The tell | three straight one-pixel lines, one of them flickering red, with dotted crosses along the middle |
| The lance | two flat lines, one over the other |
| Where it ends | nowhere: it ran on 1400 px through solid rock, and would have burned a hero there |
| The mark on the ground | a line with a plain post at each end |
| The core | a smooth red ball with a blue ball on it |

## Fix

- **The beam is painted by a shader on the sprites' own grain**, in five tones of the core's lens. The tell is a soft core that thins away from the eye, two frayed threads that close on it, and motes drawn down it. The lance has a hot heart and a torn skin.
- **It lands.** It ends on the first rock past the hero it is aimed at, and cracks of light run out from the place. Nobody is burned past that end.
- **Rock between the eye and the hero is still no cover**, as before. What is painted is what burns.
- **The mark splits the ledge with stillglass** (`TellStuff.CRYSTAL`), in place of the plain posts.
- **The red flicker is gone.** The tell counts down by closing and brightening.

The Heart's beam in phase 3 is the same `CoreBeam`, so it changes with it. Tell times, damage, widths, the closing edges and the mark's extent are unchanged.

Before (top), the tell and the lance: `shots/pass-852-core-beam.png`.

The independent grade (7.0) said the first version of the tell "already looks like a live attack". It was dimmed before the merge: blue and thin past the eye, with the hero visible through it.

## The core's new body: waiting for Sean

Two bases, no animation: **A, the eye**, a lidded eye of plant flesh round cracked crystal, and **B, the seed**, a crystal seed gripped by roots. `shots/everbloom-core-base-for-approval.png` shows both in the Veins at the game's scale (a mock-up) and at 3x. The core has no side view and never turns, so there is no profile or turn to approve. The game keeps the old core until he picks one.

## PixelLab

50 generations expected and spent, from the subscription: two pictures at 25 each, both kept.

## Tests

- New: `test_the_beam_ends_on_the_rock_it_lands_on` and `test_the_beams_light_is_the_lens_own_and_told_what_burns`.
- `test_a_guardians_mark_is_light_with_a_falloff_not_a_box` checked the dotted crosses' two constants. They are gone, and it checks the height of the glass instead.
- Mutation checks: a beam that runs through rock, one that rock before him stops, one that burns past its end, and one painted wider than it burns each fail.

The result of the local suite is in the pull request.

## Bible

New 12.277; 8.9's phases 2 and 3 point to it. The guardian briefs for the veins and the heart say what the beam looks like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The beam is painted at the sprites' grain. The core itself still isn't. |
| Bosses | 10 | 99 | The last guardian's main attack ends where it is seen to end. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's body, once Sean picks a base. The Heart's body in phase 3 is a flat ball with spikes too, and should match it.
- Skyrend's dive mark reads as brackets: brighter talons, a landing mark of her own, no island behind her lane.
- The zones' shelves are repeated strips: three or four silhouettes a zone with uneven ends, the Evercrown's first.
- Backdrops in coarser pixels than the sprites (Vorrhallow's kings, the Spires).
