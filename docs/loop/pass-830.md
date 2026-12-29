# Pass 830: the Drift Well rises round the hung shard

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grade of pass 829 names the Drift Well the weakest frame.

## Audit

| What | Before |
| --- | --- |
| Frame | 40 tiles wide in a view of 60: a third of the picture was wall |
| Floors | three ruled shelves, one thickness |
| Landmark | none, and nothing said why the pull is wrong here |
| Far wall | ribs in two flat tones, crossed by a ruled diagonal every 22 px, behind every room of the zone |

## Fix

- **The room fills the view** (60x45), in the two map cells it had (`screens: 1, 2`).
- **A shard of the meteor is the landmark** (`HungShard`, room prop `hung_shard`): 203 px tall, hung in an updraft 16 tiles wide, with twelve loose stones drifting round it. It lights the well, and you rise past it to the way out.
- **No two floors are alike**: a bank for the shrine, a thick middle floor that slopes and breaks off at a gap, a small hung shelf, and a knoll for the Shade Knight.
- **The Evercrown's far wall is the inside of a flower**: three rows of great petals with curved veins, each row at its own value.
- **Light falls on a slope's face, not on the stone behind it** (`WallLight`). Strong lights drew bright squares along every vault and ramp, in every zone. A haunch is now lit along its own underside.
- **What was played is kept**: six foes, three updrafts, the spikes, both tablets, the shrine and both doors. An old save wakes at the shrine.

Changed by eye: the first floors were still ruled lines (slopes, a knoll and a step now), the far row of petals was brighter in its shadows than in its body, and the rock's own pale edge had been taken for light.

PixelLab: 25 generations (subscription), one picture, kept at the first try.

Before and after: `shots/pass-830-drift-well.png`.

## Tests

- New: `test_the_drift_well_rises_round_the_hung_shard`, `test_the_hung_shard_rides_its_own_updraft`, `test_lamp_lights_a_haunch_and_not_the_stone_behind`, and in `tools/art/test_tilegen.py` `test_the_shipped_hung_shard_is_fresh` and `test_no_line_on_the_evercrowns_far_wall_is_ruled`.
- Changed: `test_lamp_lights_a_ramp` holds the stone behind a ramp dark. `test_a_sill_high_in_a_wall_is_no_floor` looks at the Kettleforge Stair, since the Drift Well has no such sill now.
- Mutation checks: the old room, no shard, no Glass Slug, no moved rest, a shard that never rides, stones that never drift, and light on the stone behind a slope each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.249; 3.3 counts the room among those a screen and a half wide, 8.9 says what the climb is now, and 12.238 points to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The room shows what breaks its pull, and the climb goes past it. |
| Art cohesion | 15 | 98 | A drawn landmark and a painted far wall; the walls' one-size cells are next. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. The Sky Steps still sit at their frame budget. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Evercrown's walls: hex cells at one size and contrast across huge masses. One large drawing, as the Boughs have (12.243), then the Heartwood's and the Haar's.
- A hit lost in its frame: a larger burst, and a dark silhouette behind the foe for one frame.
- Thane Vorrund's leap tell (a deep crouch) and its pink landing mark, the color of the zone's crystals.
- The Evercrown's ridge: flat spikes that cut the petals' feet in a zigzag.
- The Everbloom avatar's base, for Sean's approval.
