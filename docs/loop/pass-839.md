# Pass 839: the Windward Climb stands round the great mill

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 838 grade names the Windward Climb the weakest frame.

## Audit

| What | Before |
| --- | --- |
| Size | 40 tiles wide in a view of 60, so a third of the frame was bark |
| Landmark | none |
| Ledges | nine, evenly scattered, hung on vines that fade out in midair |
| Backdrop, in all ten rooms of the Boughs | rows of small firs in one value, under a web of thin lines |

## Fix

- **The elves' great mill is the landmark** (`GreatMill`): a dead tree with a wheel of four torn, feather-shaped sails and one lit window.
- **Every ledge belongs to something.** Three are the mill's balconies, and two great limbs hold the rest.
- **The room fills the view**, 60x44, in the map cells it had.
- **The Boughs' ridge is painted**: great crowns in three planes, pale, middle and dark. The far web of limbs is gone, and the haze is thinner so the planes keep their steps.
- **What was played is kept**: three pod throws, two hornets, the Grain Shard and the chest. Old saves keep what they took.
- **`tools/art/scene_paint.py`** draws the blockouts and asks PixelLab for the pictures, so the next landmark starts from it. The code for the firs is gone.

Found by the reach checker: the mill's top floor stood one tile too far from the west limb, which shut the way to the rest of the Boughs. It is one tile longer.

PixelLab: 50 generations (subscription), two pictures, both kept at the first try. No credits.

Before (above) and after: `shots/pass-839-windward-climb.png`.

## Tests

- New: `test_the_windward_climb_stands_round_the_great_mill`, and three in `tools/art/test_tilegen.py`: the crowns' planes and seam, the seam cut, and the mill's beams on their rows.
- Changed: `test_pogo_routes.gd` plays the three pods where they stand now. `test_a_fir_on_the_crest_is_tiered` went with the firs.
- Mutation checks: the old room, a mill that backs no floor, a lamp that never flickers, a picture hung nine pixels high, and a save that forgets the chest each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.262. `docs/art/zone-prompts.json` describes the room and the backdrop as they are.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The climb goes up through a building, then along two limbs. |
| Art cohesion | 15 | 98 | Painted landmark and backdrop; the Boughs' mid layer is still drawn in code. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | The mill explains the room's name. |

## Next

- The Boughs' mid layer: painted boughs with finer leaves.
- Skyrend's fight: one saturated color for danger, a coiled dive, thinner rain in the tell.
- The plaza's flat fountain house and the Smelter's ladle, beside finely painted things.
- Small foes: 25 to 40% larger, one dominant shape. New bases need Sean's approval first.
- Large, low-contrast forms in empty masses.
- The Everbloom avatar's base, for Sean's approval.
