# Pass 824: the Boughs' bark goes quiet behind its edge

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 823 grade's first defect, "wall texture as
bright and busy as the edge", the Boughs' bark first.

## Audit

| What | Before |
| --- | --- |
| Bark | one 32 px tile of six small plates, at one contrast from the walking line to the heart of a limb |
| Deep shade | a smooth blend in dithered steps: a smudge with no shape |
| Behind a slope's trim (found on the way) | the same small plates, bright, as a flight of squares |
| A soffit's shade (found on the way) | ended at the room's edge on a ruled line, which the busy tiles had hidden |

## Fix

- **One drawing for the zone's wood**, 40 by 24 tiles (`tools/art/barkgen.py`), laid by `StoneWall`: tall plates, long grain, furrows that open and close, a few knots.
- **The wall is darker than its edge**, and falls away faster than stone does.
- **The dark falls by plates** (`shaders/plate_shade.gdshader`), so each step ends at a furrow. Where the dark lies did not change.
- **Hollows** with a rolled lip, few and far apart.
- The drawing covers footings, and comes up to a slope's trim. In the Boughs, the soffit's shade runs on over the fill.

Changed by eye: the knots were targets at first, and six hollows stood in one frame. No generations spent.

Before and after: `shots/pass-824-boughs-bark.png`.

## Tests

- New: `tests/test_bark_wall.gd` (seven tests), and `test_the_shipped_bark_wall_is_fresh` in `tools/art/test_tilegen.py`.
- Changed: `test_the_rock_over_a_ceiling_is_no_lighter_than_the_ceiling` looks at the Taproot Vault, since the Boughs' soffit shade does that work now.
- Mutation checks: the old smooth shade, small plates left on footings, bare slopes, a soffit's shade cut at the room and crowded hollows each fail a test.

The result of the full local suite is in the pull request.

## Bible

New 12.243; 12.227 says that bark is no longer scattered in the Boughs.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; the Threshold is next. |
| Art cohesion | 15 | 98 | The Boughs' walls recede behind the fight; the Heartwood's and the Haar's wood is still tiles. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Threshold (`evercrown/threshold`): one lit centerpiece, uneven pillars, a rim on its foes. Then the Root Shrine and the Spire Stair.
- The struck foe is a pale blob under the starburst: the white for one frame, its outline and inner shade kept, the spark off its body.
- The Heartwood's and the Haar's wood as one drawing each, as 12.243.
- The Everbloom avatar's base, for Sean's approval.
