# Pass 794: Skyrend painted, not plotted

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the Warden's
colors) still waits on PR 870, and three guardian bases already wait for Sean. The pass 793 grade's first defect was
Skyrend: "smooth circles and sticks, like placeholder vector art".

## Fix

- **The body and wings are painted** by `tools/art/skyrend_parts.py`: a storm-blue roc in profile with a cream breast, a
  masked eye, a hooked beak and talons, on wings of violet quills with rain cloud banked along the arm. Four poses of the
  body and twelve of each wing. No PixelLab generations.
- **Each move has a shape of its own.** The volley's tell flings both wings wide, the dive's holds them high and shut, and
  the stoop is head down with the talons out. Before, both tells were nearly the same shape.
- **Struck down, it lies on the floor**, wings fallen and eye shut.
- Hitbox, flight, timings, reach, and damage are unchanged.
- Before and after: `shots/pass-794-skyrend.png`. Judged circling, in the volley's and the dive's tells, stooping, holding
  the gale, and struck down.

## Tests

- `tests/test_skyrend_art.gd`: the palette, whole cells and tones of every pose; the shape of each move; the floor it lies on.
- Mutation checks: a color off the palette, the volley's tell in the dive's shape, and a body drawn too low each failed
  their test. The first cells cut the wings off at the top and bottom of the beat, and the test caught it.

The result of the full local suite is in the pull request.

## Bible

New 12.216, and the look in 8.6. The guardian brief and `CLAUDE.md` follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | Skyrend sits beside the painted cast; the Storm Ledge's bands and the plaza's towers are still flat. |
| Bosses | 10 | 99 | Skyrend's two tells no longer share a shape; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The gale's column of wind (`Updraft`), a flat pale box under the painted roc.
- The Storm Ledge's smooth wavy bands and the plaza's rows of towers.
- One reserved danger color for the ground marks, which now look like pickups.
- No more guardian bases until Sean answers on the three that wait.
