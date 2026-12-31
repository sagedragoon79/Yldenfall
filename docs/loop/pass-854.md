# Pass 854: a struck foe keeps its shape

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 853 grade's weakest frame and first defect, named by most grades since pass 830: the foe you hit "dissolves into a white and brown tangle".

## Audit

| What | Before |
| --- | --- |
| The pop's tones | three, cut from the foe's own paint: a knight in plate broke into white, rust and ink all over |
| The chips | started 10 to 38 px from the body's middle, so many started inside its outline |
| The burst | started 26 px past the contact whatever the foe's depth: amber between a hound's legs |
| The flare | one of its three points leaned back, onto the hero's side of the arc |
| The Bark Knight's scars | drawn where he stands at rest: a pale square in the air over the arc in every hit |

## Fix

- **Two tones, lit from the blow's side**: white where the blow landed, one dark shade of the foe's own hue on the far side and underneath, following its outline.
- **The deepest inner lines stay**, in the shade. Three ways were tried on 12 foes: no lines (large foes went blank), ink (spots on a white hide), and the shade (kept).
- **The chips and the burst start past the foe**, and the flare has two points.
- **The scars lean with the knight**, and are left out of the pop.

No damage, reach, timing, knockback or hit-stop changed. Before and after: `shots/pass-854-struck-foes.png`.

## Tests

- New or rewritten: every sheet foe pops part white and part shade; the tones fall in broad masses; the shade lies away from the blow whichever way the foe faces; the knight's scars; the chips start clear of the body; the burst starts past the foe.
- Mutation checks, made together in one run: a shade that ignores the side, a line rule that takes in all the paint, scars in the pop, chips from the middle, and a burst that ignores the foe's depth. Each failed its own test.

The result of the local suite is in the pull request.

## PixelLab

Nothing spent.

## Bible

New 12.279. 6.7, 12.261, 12.269 and 12.271 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The struck foe reads by its shape. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | One look for every struck foe. The core's body still isn't painted. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The High Boughs' wood and leaves are brighter and more saturated than the foes in front of them, and its beetles match the bark: a value range kept for threats.
- The core's body, once Sean picks a base. The Heart's body in phase 3 should match it.
- The Drowned Warden's wave: pull the water back visibly before it comes.
- The storm's bolt over the Roost (`StormStrike`) is still plain lines and circles.
- The zones' shelves are repeated strips: three or four silhouettes a zone with uneven ends, the Evercrown's first.
- Backdrops in coarser pixels than the sprites (Vorrhallow's kings, the Spires).
