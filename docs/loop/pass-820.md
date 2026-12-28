# Pass 820: a blow that lands looks like one

**Why this pass.** No note from Sean. It is the top of the queue: the grades of passes 815 to 819 each named small hits, and the last asked for it first.

## Audit

Hit frames of seven zones, cropped to the hero and the foe.

| What | Before |
| --- | --- |
| Slash arc | a crescent 9 px thick, one tone, narrower than the hero's leg |
| Foe's flash | white for one drawn frame, on the press; over before the arc opens 0.05 s later |
| Contact point | an orange star with six orange-rimmed spikes, over the foe and the hero |
| Recoil | a lean of 0.3, hard to see |
| Chips | six, 6 px long, mostly over the foe's own body |
| Crouch's cut | the standing cut's arc, 42 px tall over a box 18 px tall |

## Fix

- **The arc** is drawn by `tools/art/slashgen.py`: about 13 px thick (18 heavy), two tones, a dark line. Its edge is where the blade's reach ends.
- **The crouch's cut** has a flat arc of its own.
- **The white flash holds 0.06 s** and the hit-stop, so the arc and the white foe share the frame. The white is lighter (0.5, from 0.85), so you see what was struck.
- **The star is gone.** The burst is a fan of seven pale gold spikes from behind the foe, thrown the way of the blow.
- **The foe leans 0.5**, and nine larger chips (14 from a heavy blow) start clear of its body.

Tried and changed by eye: the first draft kept the white at 0.85 and drew the fan in cream. Foe, fan and arc ran together in the Kettleforge. At 0.7 the independent grade still read the struck foe as a blank blob, so it is 0.5.

Before and after: `shots/pass-820-hits.png`. No damage, reach, knockback or hit-stop changed. No generations spent.

## Tests

- New: `test_the_smear_is_broad_and_reaches_as_far_as_the_blade`, `test_a_spark_throws_a_fan_the_way_of_the_blow`.
- Changed to the new rule: the flash's tests, the clock-face test (nothing may be lit over the contact now), the small foe's burst.
- Mutation checks: a one-frame pop, the old lean, a fan thrown all round, a crouch's cut with the standing arc, and an arc longer than the blade each fail a test.

The result of the full local suite is in the pull request.

## Bible

12.239, and the recoil, flash, chips and particles lines of 6.7.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A hit reads at 1x. Foes drawn in code still do not lean. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The arc is drawn at the hero's pixel size, in his steel. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Grade

6.4 from a new grader (6.8 at pass 819), on frames taken with the white at 0.7. Small hits are gone from its list. The struck foe as a blank shape was
its second defect, and is fixed above; the frames were not graded again.

## Next

- The Clockwork Alpha: less saturation, more of the den's violet on him, dust under his gallop and his landing.
- The Boughs' bark, quieter beyond a tile from the edge, and the held shield, drawn side on.
- The Everbloom avatar's base, for Sean's approval.
