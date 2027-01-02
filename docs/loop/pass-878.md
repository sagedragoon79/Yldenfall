# Pass 878 (art pass): a warning darkens what lies behind it

**Why this pass.** First and second in the pass 877 grade: the Heart's burst reads as "a blue orb", and the core's beam is thin and "the background's own blue". There were no new notes from Sean.

## Audit

| What | Before |
| --- | --- |
| The Heart's burst | The lids flung fully round, so no lid showed and the eye was a ball |
| The hero against it | His cape's pale edge lay on pale crystal, and broke up |
| The beam's tell | Blue light over a blue room, kept dim on purpose (12.277) |
| The lance | A thin, see-through skin, and nothing where it met the hero |

## Fix

- **The eye is forced open for the burst, not wide**, so it keeps its lids and reads as an eye.
- **Its crystal goes dark for the tell, with only its cracks lit.** The gold shell is then the brightest thing in the frame.
- **The air a beam will burn goes dark first**, behind the hero and between the tell's own threads. The tell is no brighter than it was.
- **The lance has a dark edge**, as wide as what burns.
- **The lance breaks on the hero it strikes.** One that misses, or that he dashes through, shows nothing.

No damage, reach, tell time, width or hitbox changed. Before (left) and after: `shots/pass-878-dark-behind.png`.

Also: the workbench's picture of the Everbloom's veins is shot from the top ledge, so the core is in it.

## PixelLab

None spent. The dark crystal is the painted ball, moved down the sky ramp by `core_eye.py`.

## Tests

- New: `test_the_crystal_goes_dark_before_the_burst`, `test_a_beams_tell_darkens_what_is_behind_the_hero` and `test_a_lance_breaks_on_whom_it_strikes`.
- Changed: the Heart's eye is expected open, not wide, before its burst.
- The last new test found a fault in this pass's own first version: the lance broke on a hero who had dashed through it.
- Mutation checks: a burst flung wide, a crystal that stays lit, a shade over the hero, a lance that never breaks, and one that breaks on a dodge. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.303. 12.277 and 12.302 point to it, and the guardian brief follows.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The final fight's two weakest warnings stand off what is behind them. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart is an eye in every state. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Heart's face, if Sean approves its base.
- Skyrend's wings: one feathered mass at the root, so they don't bend like jointed arms (`skyrend_parts.py`).
- The Thorn Yard, "a test room": break the rectangle, vary the platforms, one landmark.
- The sword's arc: a broken trailing edge and a near-white leading edge (`slashgen.py`).
- The Warden's waves should show which way they travel (`wavegen.py`).
