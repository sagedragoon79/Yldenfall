# Pass 834: every platform stands on something of its zone

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grade of pass 833 names one thin, ruled truss under platforms in every zone, first and in five frames.

## Audit

| What | Before |
| --- | --- |
| Standing runs | 144 in these zones: 64 in the Tower, 35 in the Heartwood, 30 in the Haar |
| Drawn as | two posts of 4 px and a brace, in code, in a style a zone (passes 596 to 637) |
| Outline | a table, in every zone, whatever the style |

## Fix

- **Four painted supports a zone** (`StandingSupport`) in the Heartwood, the Haar and the Sunken Spring, the Tower and the Trials, the High Boughs, and Hearthroot: stumps and log piles, jetty piles, plated legs and furnace piers, living limbs, market piers.
- **A run is not a table**: a short one stands on one support, a longer one on a stout and a slight one, and none is used twice until all four are.
- **Behind the play**: a step down in value, dark under the board, a contact shadow at the foot.
- **The old painters are gone**: four posts and four frames, about 400 lines.

Changed by eye: the foundry's rust first came out orange and its supports too dark to see, the marsh's weed came out violet, the Boughs' limb was the reddest thing in the room, and the canopy bridge had six supports where four do.

PixelLab: 75 generations (subscription): five sheets, each at the first try.

Before and after: `shots/pass-834-platform-supports.png`.

## Tests

- New: `test_plank_every_standing_run_stands_on_painted_supports`, `test_plank_a_painted_support_reaches_from_the_board_to_the_floor`, `test_plank_a_room_holds_its_supports_picture`, and `test_the_shipped_platform_supports_are_fresh` in `tools/art/test_tilegen.py`.
- Changed: the tests of posts and frames cover only the zones that still draw them. Two are gone with what they tested: the iron columns set in from a board's ends, and the lashed frame that followed raked legs.
- Mutation checks: two alike side by side, no air between two, one past its board's end, the old trestle kept, the picture let go, and a cut of the wrong height each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.253; 12.81, 12.85, 12.105 and 12.113 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | A platform says which zone it is in. |
| Art cohesion | 15 | 98 | The supports are painted as the landmarks are; the Evercrown's ridge still has flat spikes. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Small foes sunk in the scene: the Evercrown's grey knights and mauve crawlers, a lighter value band and one accent color.
- Skyrend's dive (a held, coiled pose) and her wings as one mass of feathers.
- The plaza: full-size house fronts, and one clear answer to sky or cavern.
- The Evercrown's ridge: two depth layers of petal and root forms, where flat spikes stand behind the painted bud.
- The Heartwood's and the Haar's walls, one large drawing each.
- The Everbloom avatar's base, for Sean's approval.
