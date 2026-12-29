# Pass 829: the Drowned Market stands round its great scale

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grade of pass 828 names the Drowned Market the weakest frame.

## Audit

| What | Before |
| --- | --- |
| Floor and ceiling | flat, the full width of 80 tiles; 23 rows in a view of 34 |
| Landmark | none: the ore market showed nothing of ore or of selling |
| Fall | eight tiles wide, out of a slot in a flat roof, its top a ruled line |
| Town | awake, it had no light of its own |

## Fix

- **The room fills the view** (80x34), in the two map cells it had (`screens: 2, 1`), with its floor at eight heights.
- **The market's scale is the landmark** (`GreatScale`, room prop `great_scale`): tipped by its last load, with stillglass grown up through the ore. It lights the dais and breathes.
- **Both pans are floors**, and the Glass Key lies in the high one.
- **The fall comes over a lip**, out of the king's conduit. A stream fed from one side now arcs off its lip, in the Waterfall Stair too. A fall six tiles wide or more lights its banks and stands in mist.
- **Three lamps burn once the town wakes.** A `prop:` line takes a flag, as a person's does.
- **What was played is kept**: three foes, five people, two finds, both doors. Old saves keep the finds and wake on the dais.

Changed by eye: the first layout left the bottom third dark (everything moved down four rows, and the vault over the scale is taller), the pans came out red on the bark ramp (umber and ochre now), the Ringreader stood inside his lamp, and the lamp in the sunken court lit the slope beside it in squares (it stands by the stair now).

PixelLab: 25 generations (subscription), one picture, kept at the first try.

Before and after: `shots/pass-829-drowned-market.png`.

## Tests

- New: `test_the_drowned_market_stands_round_its_great_scale`, `test_the_great_scale_breathes_its_own_light`, and `test_the_shipped_great_scale_is_fresh` in `tools/art/test_tilegen.py`.
- Changed: `test_every_fall_lands` holds the market's lip, its arc and its light. The Glass Key's cell moved in two others.
- Mutation checks: the old room, no `deck:` line, lamps with no flag, a light that never breathes, and a lip with no arc each fail one of the three.

The result of the local suite is in the pull request.

## Bible

New 12.248; 3.2 says where the key lies and how large the room is, and 12.208 points to the lip.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The market shows its trade, and the way through goes round it. |
| Art cohesion | 15 | 98 | A drawn landmark and a fall with a source; walls as one-size texture are next. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. The Sky Steps still sit at their frame budget. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Evercrown's walls: hex scales at one size and contrast across huge masses. One large drawing, as the Boughs have (12.243), then the Heartwood's and the Haar's.
- The Evercrown's far wall (`assets/bg/evercrown_*`): ruled diagonals and flat spikes behind every room of the zone.
- The hero's raised shield, a flat orange rectangle: side on, a rim, a boss, metal values, his hand behind it.
- Foes lost in the scene (the Evercrown's grey knights, the Smelter's dwarf): one accent color each.
- The Everbloom avatar's base, for Sean's approval.
