# Pass 789: lamps light what stands beside them

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) still waits on PR 870, and three guardian bases already wait for Sean. Next in line was the pass 785
grade's complaint about lamps: "ringed halos that light nothing".

## Fix

- **No more rings.** Lamp posts, candles, glowing fungus, steles, chests, shrines, pickups, lit windows, and the forge
  drew their glow as flat discs, and each disc's edge was a ring. They now share one soft falloff (`SoftGlow`). The
  lanterns painted in Hearthroot's and the Haar's mid layers had two dotted circles, and take the same falloff.
- **The stone is lit** (`WallLight`). Floors, walls, ceilings, and ramps that face a lamp take its color, less with
  distance and angle, and not through stone. A secret's cover is lit like the rock beside it, so light gives nothing away.
- **Townspeople stand in the light.** Their own colors lift toward a near lamp's. The hero and foes are unchanged: light
  on them stays Sean's call.
- A fire seal keeps the light it already laid on its stone, and doesn't get a second one.
- Before and after: `shots/pass-789-lamps.png`. Looked at in 16 rooms, across eight zones. No PixelLab generations.

## Tests

- `tests/test_lamp_light.gd`: the falloff, the lit floor, wall, and ramp, the shadow behind stone, a secret's cover, the
  people, and a lamp that goes out. `tools/art/test_tilegen.py`: the painted lanterns.
- Mutation checks: light through stone, an unlit cover, unlit people, and a disc lamp. The unlit cover passed at first,
  so the test now puts a cover under a lamp. All four fail their test.

The result of the full local suite is in the pull request.

## Bible

New 12.211. The halo in 12.106 follows it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Lamps belong to their rooms; the townspeople and several backdrops are still flat. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The townspeople, "flat pegs" beside the hero.
- An independent grade is due after pass 790.
- No more guardian bases until Sean answers on the three that wait.
