# Pass 793: nothing in the Boughs hides in the green

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the Warden's
colors) still waits on PR 870. Next came the pass 792 grade's list, and its first new defects: the Boughs' green foes hide
in the green, and the hero's afterimage reads as a rendering error.

## Fix

- **The Boughs' foes wear autumn.** The Leaf Mantis is the red of a turned leaf, the Bark Knight is russet, and the Seed
  Bomber's wings are gold. The mantis still hides as a leaf cluster, one that has turned.
- **The mantis has all its legs.** The importer dropped thin dark limbs as if they were the source's soft rim.
- **A dash's ghost is the hero's own frame**, in his dyes and with his sword, faded. It was a flat green silhouette.
- `castgen.py --only=NAME` rebuilds one sheet. A full rebuild of the cast was checked first: it gives the shipped pixels.
- No PixelLab generations were spent. Before and after: `shots/pass-793-autumn.png`.

## Tests

- `test_the_boughs_foes_are_not_the_green_of_its_leaves`: every animation of the three, lit by the room, is warm.
- `test_the_mantis_keeps_its_thin_legs`: no loose pixels under the body while it stands, stalks or rears.
- `test_a_dashs_ghost_is_the_heros_own_drawing`: the ghost's frame, dyes, strength and fade.
- Mutation checks: the old sheets and the old silhouette each fail their tests.

The result of the full local suite is in the pull request.

## Bible

New 12.215; the High Boughs' row in 7, the dash in 6.7 and the key's exceptions in 12.149 follow it. The enemy style guide
gains the rule that a foe never wears its backdrop's main color.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged; the dash's trail is cleaner to look at. |
| Combat and enemies | 15 | 99 | The Boughs' foes read at a glance. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | The Storm Ledge's bands, the plaza's towers, and the smith's portrait are still flat. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The Storm Ledge's smooth wavy bands and the plaza's rows of towers.
- Props that belong to nothing: the plaza's banners, lanterns and lone doorframes, and the Storm Ledge's stair blocks.
- The smith's portrait, cruder than the townspeople's.
- No more guardian bases until Sean answers on the three that wait.
