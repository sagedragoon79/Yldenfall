# Pass 813: the taproot is a cable of great roots

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue: the pass 812 grade put the Taproot
Vault's trunk first, "a flat brown shape with even wavy lines and cut-out orange crescents", and the pass 811 grade named it too.

## Audit

| What | Before |
| --- | --- |
| The trunk | one flat brown, five even wavy lines, a ruled 3 px light edge; drawn two rows at a time in code, some 1,300 rectangles a frame |
| The foot | a straight-sided skirt |
| The bites | half-circles cut out, with an orange line of one width |
| Healed | the bites vanish and the wavy lines pulse yellow |

## Fix

- **Form**: five great roots and four thin ones, painted with the backdrop's own limbs (`rootwork.Limb`), wind about each other and part at the
  foot. The west is lit, the east is in shade.
- **Bites**: tooth scallops, torn bark, pale grained wood that is dark above and light below, and sap that wells and runs down in threads.
- **Healed**: an upright scar of fresh wood in a swollen lip, and sap that pulses up the furrows of each root.
- **Light**: the sap lights the room, faintly at the bites and widely once it runs.
- **Changed by eye**: the first draft was as bright as the platforms, so all of it is a step darker. The first scars were rings that looked like
  log ends, and the second looked like leaves.
- Scenery only, as before. No PixelLab generations. New painter: `tools/art/taproot_paint.py`.
- Before and after: `shots/pass-813-taproot.png` (old, bitten, healed).

## Tests

- `tests/test_rooms.gd`: the bitten-and-healed test reads the pictures now, and two are new: lit from the west with a flared foot, and sap that
  stays on the root with drops that hang from its threads.
- Mutation checks: no bites cut, one flat light, sap beside the root, and feet that don't spread each fail a test.

The result of the full local suite is in the pull request.

## Bible

New 12.235. 12.233 points to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The taproot matches the painted hollow; the Wellspring and the Roost do not match theirs yet. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | About 90 textured rectangles for the healed root, one for the bitten. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Evercrown's foes: one cyan crystal hides five small dark bodies (a smaller crystal, placed by species, a rim light on each body).
- Rooms as rectangles cut into black: vary the wall's thickness, break the corners with large roots and overhangs.
- The Thicket Road's archer matches the soil, and its shot is a thin dark line.
- The Boughs' backdrop, the Wellspring's flat rectangles and the Roost's hard-edged clouds and rocks.
