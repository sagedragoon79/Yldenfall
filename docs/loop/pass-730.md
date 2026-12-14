# Pass 730: Snapcrown's vine is aimed, and its tip cracks where a jump would clear it

Date: 2026-12-14. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on to
Snapcrown. This is also the fifth pass since the last independent grade, so the grade follows
the merge. No PixelLab generations or Autosprite credits were spent: the Bloom is drawn in code.

## Audit

Pass 712 made the bite hold its aim and the vine strike only as far as it has come. It left
open that the lash is a thin string of beads beside a cart-sized bulb, that a jump answers the
vine more easily than the Stride the fight names, and that nothing in the bite's tell says a
jump is no answer. Played again in the sealed Crown-Leaf with pass 729's question: is every
attack aimed at the hero, so that standing still is never the answer.

A scripted hero stood still for 20 s at nine places along the leaf's west half and on a low
and a high perch, in each phase.

- **The bite and the seeds held.** The bite falls where he stood as the jaws stopped; the seeds
  are thrown at him wherever he stands.
- **The vine was not aimed.** Its runner's bud sat 170 px off the root whoever stood where. From
  afar the Bloom alternates the vine and the seeds, so for a hero more than 182 px from the root
  every other move was a whip that fell short: six whips in 20 s in phase 1, none reached him,
  at 40, 120, 200 and 280 px from the west wall and on both perches. Only the seeds (90 lost)
  found him.
- **A jump answered the vine from anywhere.** The lash is 14 px tall along the leaf; pass 712's
  test had a jump clear it at every distance and timing it tried.
- The perches are the seeds' and the brood's, as before: nothing on the leaf reaches 96 px up.

## What changed

Design bible 8.5; `docs/art/guardian-briefs.json` (the vine's tell, effect and counter, the
strategy); `Snapcrown`; `workbench/capture/capture_all.py`.

- **The runner follows him** (`_aim_whip`, `WHIP_PAST`, `WHIP_LOCK`). Through the tell its bud
  sits 16 px past his far side, never nearer the root than 170 px and never past the wall. For
  the tell's last 0.15 s it holds still and lit. The bud now stands up on a curled shoot as the
  tell runs on, the height of a knee: where the tip will crack.
- **The lash runs at one speed** (`WHIP_SPEED`, 170 px in 0.175 s, about 970 px/s), so a longer
  reach takes longer to arrive (0.46 s to the far wall).
- **The tip cracks at the bud** (`cracking()`, `crack_rect()`, `_draw_crack`). Where the lash's
  head reaches the bud, it rears up out of the leaf into a thick hook 80 px tall and 32 wide,
  three quarters of it rootward, for 0.15 s, with a spray of thorn chips off its top. 80 px is
  taller than a jump (68.6) and short of the low perches (96).
- So standing still anywhere on the leaf is struck. The answers are a stride into the lash as
  its head arrives, or a step out past the bud begun as it holds (from 300 px off). A jump at
  the bud is struck; a jump short of it, nearer the root, still clears the flat lash.
- **The workbench has a fight frame of the Bloom** (`fights/snapcrown-vine-tell.png`, half a
  second into the tell with the bud standing just past a hero 280 px off the root). Pass 712
  asked for one.
- Looked at in fight frames: the tell (the runner along the leaf to a lit bud standing behind
  his heel), and the crack 1, 3, 5 and 7 frames after the lash arrives (shot once with the hit
  turned off, since a hit's hitstop freezes the frame on the hook's first rise). The hook rises
  behind him and over his head; it is drawn behind him, as the whole plant is.

## Tests

New `test_the_vine_is_aimed_and_its_tip_cracks_at_the_bud` in `tests/test_snapcrown_arena.gd`
(17 checks). In phases 1 and 2: standing still at eight places on both sides of the root, 150
to 440 px off, he is struck and the bud sits 16 px past him (or at the wall, or at the shortest
reach); walking off through the tell he is followed, the bud holds for the last 0.15 s, and
walking on past it is clear; a jump at the bud, 175 to 340 px off, pressed 0.27 to 0.03 s
before the lash, is struck nine times of nine; a stride into the lash, 175 to 440 px off, is
clear three of three; a step away begun as the bud holds is clear from 300 px. And the crack
is taller than a jump and short of the low perches.

`test_the_vine_strikes_only_as_far_as_it_has_come` keeps its timing checks. Its jumps now stand
80 to 135 px off, short of the bud, and its "past the bud, 195 px off, it does not reach" check
is gone: nothing is out of reach now.

The scripted hero stands clear of the bounce pods under the high perches (x under 140 or over
820): a jump that lands on one is thrown clear of everything.

Mutation checks: with the runner unaimed (170 px always), 10 checks fail (standing still is
struck at 2 of 8 places, the bud is not followed, 6 of 9 jumps clear). With no crack, 2 fail
(9 of 9 jumps at the bud clear, in each phase).

Full suite on this PC: its count is in the pull request's description and on the workbench.

## Open for Snapcrown

- The bite's tell still says nothing of a jump being no answer (pass 712).
- The flat lash is still a string of beads beside the cart-sized bulb; the crack's hook is the
  first part of the vine with weight. An art pass could carry the hook's thickness down the
  lash.
- A hero on a low perch is reached by the seeds and the brood alone: the crack stops 16 px
  under the planks. In phase 3 the bite still never rises to him (pass 729's perch question,
  answered for Gloamweaver by having her climb).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Snapcrown's vine is aimed at the hero and its tip cracks where a jump would clear it, so the Stride is the answer the fight names. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The independent grade for pass 730 follows the merge. Then the second round goes on in the
rush's order: Skyrend (`-- --practice=7`), whose first round left open that the workbench's
roost-tell picture crops it at the frame's bottom edge. Ask of every attack: is it aimed at the
hero, so that standing still is never the answer; and of every perch, what reaches him there.
The marsh road's rain and fog overlay is still the grade's first art defect, and old Hearthroot
the first of pass 725's.
