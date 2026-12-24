# Pass 782: the Haar's fog hangs in the air, and the catalogue shows the thing itself

**Why this pass.** The first item of the queue: twenty-five catalogue pictures showed a tiny figure in a wide
frame. That was a small fix, so the pass also took the defect the last two grades both name: the Haar's fog.
No new notes from Sean, here or on the remote workbench.

## Audit

- **The catalogue.** Each thing drew correctly alone. In a full run the Haar Wyrm builds his cistern and its
  pipes on his parent, the stage every later thing shared, and only the guardian was freed. So the cistern
  stood behind the Marsh Hag Matriarch and everything after her that is wide or drawn from code, and all twenty pickups.
- **The fog.** It was one sheet over the view, stone included. Its wisps ran down the walls as hard dashes, and a
  lamp by a wall cut a black bite out of the mass. The light fell off in three steps of 2-pixel dither.

## Fix

- `things.gd` gives each thing a stage of its own, freed with all it built.
- The fog has a map of the room's stone (`Fog._map_rock`, `Room.holds_murk`). Stone is a still, dark shade with no
  wisps, and a light reaches a tile or so in. A fake wall is stone to the map until it is found.
- The light and the halo take fourteen steps a pixel fine. The halo reaches nearly to the pocket's rim.
- Wisps curl and are soft at the sides. Banks lie flat and differ more.
- Before (left) and after: `shots/pass-782-fog.png`.

The fog's density, the pockets' radii and `clear_at` are unchanged, so the Lantern Ghost plays as it did. The
shape of the walls does show further through the murk than it did.

## Test

- `test_the_fog_keeps_out_of_stone`: air, a face, deep stone, past the edge, a fake wall before and after it is
  found, and torn floor.
- `test_fog_pockets_waver_and_dither`: a step is under a tenth of the picture, and the halo's numbers match the CPU's.
- `test_a_guardian_leaves_nothing_on_the_captures_stage`.
- Mutation checks: with a hidden wall shown to the map, the torn floor not read again, the light back in three steps,
  and the stage shared, the matching check failed each time.

## Bible

New 12.204; 4.5, 12.108 and 12.182 now point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Haar reads as mist in a timber room; the backdrops still read as flat shapes. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Marsh Hag Matriarch's base, for Sean's approval.
- The same rope-hung trays and trestles in every zone: give each zone its own supports.
- The Drowned Warden's colors in the room, once PR 870 is merged.
