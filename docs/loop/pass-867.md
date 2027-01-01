# Pass 867: the Heart's burst is warned of in gold, and struck in glass

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 866 grade ranked the Heart's burst first: its warning and its strike wore the same pale cyan. Its third defect, the gold spike outlines that cross the hero's legs, belongs to the same rule. Neither needs an approval.

## Audit

| Mark | Before |
| --- | --- |
| The Heart's burst, and a crystal seed's | a pale cyan shell with filled pale splinters, then a pale cyan burst |
| The ground it blasts | a cyan line, a cyan split, and cyan shards at its ends |
| The splinters that fall as it gathers its wave | pale cyan |
| The Crystal Dwarf's and the cracked king's spikes to come | gold lines drawn over the hero, with nothing inside |

## Fix

- **The warning is empty and gold, and the strike is filled and glass.** Bright gold climbs the shell from the ground to its crown as the time runs out.
- **Spike outlines stand behind the hero.** In the Flooded Hall, only the part behind him is under the water, and the rest is drawn over it (`TellLayer`). The gap follows his pose: the independent grader saw the outlines cross his cloak and shield as he guarded, so it widens as he guards or moves.
- **Each outline has two faces in shadow**, so it reads as one crystal.

Damage, reach, tells, and timing are the same. Before (top) and after: `shots/pass-867-gold-burst.png`.

Three ways were tried in the Flooded Hall: all of the outline under the water (the gold washed out), all of it both under and over (the water mirrored it as specks), and each part once (kept). A small splinter at each spike's foot was tried and dropped as a tangle.

Not yet held to the rule: the core's beam, which waits for its body, and Thane Vorrund's rising shards and Skyrend's stoop.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_heart_arena.gd`: `test_the_bursts_warning_shares_no_color_with_the_burst`.
- New in `tests/test_tell_glint.gd`: `test_a_spike_to_come_stands_behind_the_hero_wet_or_dry`.
- Updated: the tests of the shell's rim and splinters, of the ground mark, of the Heart's tones, of the dwarf's lane, and of the empty spike.
- Mutation checks: a glass edge in the warning, filled splinters, a cyan ground line, an outline over the hero, no gap for him in the water, and a warning kept as the spike stabs. Each fails its own test.

The result of the local suite is in the pull request.

## Bible

New 12.292, which 12.289 and 12.291 point to. The Heart's guardian brief says what its marks look like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The hero stands clear of what warns him. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The Heart's warning can't be taken for its strike. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- Thane Vorrund: one set of value steps for both phases, and a quieter magenta when he is cracked.
- The dwarf king statue behind the throne hall, in pixels as fine as what stands before it.
- Foes vanish in the Threshold and the Boughs: a darker backdrop behind the walkway.
