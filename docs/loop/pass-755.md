# Pass 755: the hero's jump is a pose of its own

Date: 2026-12-19. No new notes from Sean. The queue's first item is the hero art gap pass 754
found: **"his jump's rise frame reads as the idle pose, so the fight pictures where he jumps a
tell still look stiff."** This pass makes the clip in PixelLab and wires it in.

PixelLab cost, stated before spending: 6 to 15 generations expected of the 4,340 left in the
subscription. Spent: **4** (one skeleton-v3 take at 3, one pixminimax take at 1). No credits and
no Autosprite credits were spent.

## Audit

The 128 px hero's jump (2026-11-26, "knees tucked at the apex, hands low and ready") gave the game
three held frames: `rise` frame 2, `apex` frame 3 and `fall` frame 6. Looked at on a contact sheet,
the rise stands upright with the legs together and straight, and the fall is nearly the same
figure with the knees a little bent. Slid over the idle frame, the rise's silhouette overlaps it by
0.77 (intersection over union), which is what the grader saw: the idle stance in the air.

## The fix

- **A new clip, written as poses.** PixelLab's skeleton-v3 takes a motion as one pose per frame
  (pelvis, lean, each foot, each hand). The take lifts both feet, drives the front knee to the
  waist with the back leg trailing for the rise (frames 1 to 3), tucks at the top (frame 4), and
  scissors the legs apart with the arms lifted for the fall (frames 5 to 7). It came out in strict
  profile, on model, with the cloak streaming, at the same 176 px frame as every other clip. Kept
  on the first take.
- **A second take in pixminimax, described in words, was rejected**: its first three frames stand
  on the ground, the figure is drawn larger, and the hair changes shape.
- **Wired in** (`art/autosprite/manifest.json`, sheet `hero128`): `rise` picks frame 2, `apex`
  frame 4 (was 3) and `fall` frame 6, with the sword hand marked again on every frame, since the
  near arm now trails at the hip on the rise and is bent across the chest after it. Only
  `hero128`'s sheet and its jump strip changed; the generators rewrite every sheet on this PC with
  other line endings and PNG bytes, and those were put back.

Judged by eye in the game at 4x (`--shot-pose=rise:0`, `apex:0`, `fall:0` in the gym): the rise
reads as a leap at a glance, the apex as a tuck, and the fall as a stride coming down. No stray
props, no drift in the hair or the armor.

## What it did not fix

- The fall's cloak streams back, as on the rise; a cloak blown upward would say "falling" more
  plainly. One more take could try it; the legs carry the read today.
- Each of the three is still one held frame. The feel rework's note that "the jump was three held
  poses" (design bible 6, the feel rework) stands: the clip has three rise frames and three fall frames to play, if a later
  pass wants motion inside each.

## Checks

`test_the_jump_is_not_the_idle_stance_in_the_air` (`tests/test_animation.gd`, new): on the
`hero128` sheet the rise and the fall each overlap the idle silhouette by less than 0.66, with the
idle slid up to 40 px up or down and 12 px either way, and the rise still marks the sword hand.
Now: rise 0.55, fall 0.59.

Mutation check: with the old sheet put back, the test fails on the rise (overlap 0.77).

## Also

- Design bible 13.5: "The jump is three poses of its own (pass 755)", with the rule and why
  writing poses cured the stiffness that section had recorded for skeleton-v3 jumps.
- The five jump pictures in `workbench/catalog/fights/` are redone after the merge.
- Both calls are in `art/pixellab-ledger.csv`.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged in numbers; the jump now looks like one. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The hero's jump has poses worth showing. The foes' mixed styles, the grade's second defect, are untouched. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.8.

## Next

- **The standing guardian item's fourth round starts with the Haar Wyrm** (`-- --practice=1`),
  with pass 753's ask: does the fight tax the player for something he cannot read.
- The pass 753 grade's second and third defects, in its order: the foes read as assets from
  separate games; the tells barely exist (the core's beams, Snapcrown's vine).
- Still open: the 100 ms room budget (pass 746); the 13th palette ramp, waiting on Sean (pass
  740); painting the Everbloom's heart on the core's pattern (pass 753); a fall with the cloak
  blown up (this pass).
