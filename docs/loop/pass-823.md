# Pass 823: the Sunlit Bough grows round one great limb

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grades of passes 821 and 822 name rooms
assembled from tiles, and the Sunlit Bough next.

## Audit

| What | Before |
| --- | --- |
| Frame | 23 rows tall in a view of 34: a third of the picture was bark |
| Roof and floor | one ruled line each |
| Landmark | none: a post three tiles wide and two trestles |
| Tablet | hung in the air, four rows over the floor |
| Slopes, in every zone (found on the way) | the ground under each took a wall's level trim, so a ramp was drawn as stairs |

## Fix

- **The room fills the view** (60x34), with `screens: 2, 1` where it was.
- **One great limb is the landmark.** It grows from a trunk in the east, over the road and the thorns, and is walked up to the Grain Shard.
- **The road falls and rises** by slopes: a bank, a root, a knoll with the tablet on it. No trestle is left.
- **What was played is kept**: both pods' throws, the seven thorns and the pocket behind the bank. Old saves keep the three finds that moved.
- **A slope's trim runs down the slope.** Two new tiles in each code-painted atlas fill the two slots that were empty.

Changed by eye: the first picture showed the stairs under the slopes. No generations spent.

Before and after: `shots/pass-823-sunlit-bough.png`.

## Tests

- New: `test_the_sunlit_bough_grows_round_one_great_limb`, `test_a_slopes_trim_runs_down_the_slope`.
- Changed: `test_pogo_routes.gd` plays the room's two pods and its thorns where they stand now.
- Mutation checks: no tile under a slope, the mirrored tile, a wrong move for the shard, and the old room each fail a test.

The result of the full local suite is in the pull request.

## Bible

New 12.242; 3.3 counts the room among those rebuilt.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Sunlit Bough has a landmark, slopes and five heights; the Threshold is next. |
| Art cohesion | 15 | 98 | Slopes read as slopes in every zone. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Threshold's even pillars (`evercrown/threshold`), then the Spire Stair, a 40-tile shaft of alike decks.
- The struck foe is a pale blob under the starburst: the white for one frame, its outline and inner shade kept, the spark off its body.
- The Gloamweaver's drop tell: lower in the frame, a rim, paler fog behind her.
- The Everbloom avatar's base, for Sean's approval.
