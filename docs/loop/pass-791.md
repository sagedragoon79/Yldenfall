# Pass 791: every house is somebody's

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) still waits on PR 870, and three guardian bases already wait for Sean. Next in line was the first new
defect of the pass 790 grade: the towns' houses are placeholders, one round-topped shed, with doors shorter than the
villagers.

## Fix

- **Fourteen houses painted**, in six towns. The grade named two towns; the same shed stood in Amberlee, Kettleforge,
  Lampwick, Polesend, Sylvarre, and Carillon. Each is now its own PixelLab painting at the hero's density, built from
  what its town stands on, and shows whose it is.
- **Doors at human scale.** The shed's door was 30 px high beside people of 44 to 46. The lowest is now 46, the hero's
  height. Six houses came out with doors too low, so they were scaled up and redrawn finer (style guide 1e).
- **Lit windows are lights.** They fall on the ground and the people, and clear a little of the Haar's fog.
- Amberlee's houses still stand boarded and dark until the spring runs. Two houses moved: Amberlee's third from over the
  sap pool, and Lampwick's third from under a deck.
- PixelLab: 198 generations on the subscription, no credits. Before and after: `shots/pass-791-houses.png`.

## Tests

- `tests/test_houses.gd`: each house stands once, its door against everyone in its town, footing and headroom,
  Amberlee's dark windows, and a window's light in the fog. On its first run it found two towns the audit had missed.
- Mutation checks: a repeated house, a low door, a house in a wall, a town that never goes dark, and a window that is no
  light. Each fails its test.

The result of the full local suite is in the pull request.

## Bible

New 12.213; 3.2's Lampwick follows it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | The towns match Market Row; several backdrops and the small foes are still flat. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The pass 790 grade's other shapes that read as unfinished: the Throne Hall's flat blue panel, the Deep Roots' plank
  door, the Sunlit Bough's square stump, and the Storm Ledge's clipped clouds.
- The townspeople, evenly spaced: group them around something they do.
- No more guardian bases until Sean answers on the three that wait.
