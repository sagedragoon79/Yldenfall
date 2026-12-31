# Pass 855: a struck foe keeps its own colors

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 854 grade's first defect, named by most grades since pass 830: the struck foe. "The near-white flash erases interior detail, and sparks cover the outline."

## Audit

| What | Before |
| --- | --- |
| The pop | a white fill in two tones: the drawing that says which foe it is was gone. Four kinds of fill had failed |
| Behind the foe | a blue cut and a two-point flare, with their ends sticking out round the outline |
| Over the arc | pale squares: a puff of cream dust from the foe's middle, older than the chips |
| The burst and the chips | started at the edge of the foe's box, but a recoiling foe is drawn past it |

## Fix

- **The foe keeps its own paint**, lifted: darks to about twice their light, lights hardly at all, in the same hue. Only the edge toward the blow is white, and no thin limb is all white.
- **The cut, the flare and the dust are gone.**
- **The burst starts 10 px past the foe, and the chips 8**: six chips, from nine, and ten on a heavy blow, from fourteen.

Five looks were compared side by side in the hit frames of seven zones before one was chosen. No damage, reach, timing, knockback or hit-stop changed. Before and after: `shots/pass-855-struck-foes.png`.

## Tests

- New or rewritten: all 25 sheet foes pop in their own paint, lifted, with a white edge of at most a quarter of them and no new white; the lift keeps hues and inner lines; the edge is toward the blow whichever way the foe faces, and a thin leg has none; the burst and the chips leave clear room; no dust is thrown.
- The first run found a real fault: a flat gain blew the Lantern Ghost, the Spring Eel and the Spire Sentinel out to white. The lift is a curve because of it.
- Mutation checks, made together in one run: no lift, no thin-limb rule, an edge on the far side, no gap for the burst, none for the chips, the dust put back, and scars in the pop. Each failed its own test.
- The tests read the shader's rule from its copy in `Enemy`: a headless run draws nothing. The shader itself was judged in the captures.

The result of the local suite is in the pull request.

## PixelLab

Nothing spent.

## Bible

New 12.280. 6.7, 12.261, 12.271 and 12.279 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | You see which foe you hit. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The hit frame uses the foes' own art. The core's body still isn't painted. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Veins and the Threshold: platforms, trunk, walls and backdrop share one violet value. Platform tops two steps lighter, what is behind them darker or grayer, and three or four shelf shapes grown from the flower.
- The High Boughs' wood and leaves are more saturated than the foes in front of them.
- Backdrops in coarser pixels than the sprites (Vorrhallow's kings, the Spires, the Windward Climb).
- The core's body, once Sean picks a base.
- Skyrend's stoop: wind, claws and the hero's afterimage pile up on the hero.
- The storm's bolt over the Roost (`StormStrike`) is still plain lines and circles.
