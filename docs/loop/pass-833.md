# Pass 833: the Hall of Still Water stands round the flood it stopped

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grade of pass 832 names Thane Vorrund's leap tell the weakest frame, for his hall more than the tell.

## Audit

| What | Before |
| --- | --- |
| Frame | 60x23 tiles in a view of 60x34: a third of the picture was wall |
| Landmark | none; the Throne Hall had no throne |
| Backdrop | two rows of flat spikes, in every room of the zone |
| The king | no light on him from the room |
| Leap tell | the axe shouldered, so its head was lost against his body and his crystals |

## Fix

- **The room fills the view** (60x34), in the two map cells it had, under a stepped vault.
- **The great window is the landmark** (`StillFlood`): the flood broke through it nine years ago and hangs there, stopped. It falls once, when he weeps, and the window is dry from then on.
- **There is a throne on the dais** (`KingsThrone`), with stillglass grown up through its back.
- **The window's light lies on the king's edge** (`rim` in `foe_light.gdshader`).
- **The leap is a deep crouch** with the axe hauled up clear behind him, and light that grows on its blade, in both phases.
- **Vorrhallow's ridge is broken arcades** standing in the flood, in every room of the zone.
- **What was played is kept**: the floor, the dais, both doors and every number of the fight, nine rows lower.

Changed by eye: the water and the throne first outshone the fight, so both are drawn a step down. The cracked king's crouch came back with a third fist at his hip, which was edited out. The blade's light first trailed the axe, because a tell leans the whole figure.

Found by the tests: the old vault stopped a held jump 98 px over the king's crown and put the hero down on it. With the vault gone, the scripted climb of pass 714 swung too high, missed, and dropped onto the ward. The script now lets go of Jump and cuts when the crown is in reach, as a player does, and all ten climbs land free for any release from 24 to 64 px.

Found by the art tests: the first arcades let the near row rise over the far one, and their stillglass didn't count as the far row's lights (12.83). The far arches all stand now, and the near row keeps 14 px under them.

PixelLab: 79 generations (subscription): the window and the throne at the first try, two crouches and one repair, and two clips.

Before and after: `shots/pass-833-still-water.png`.

## Tests

- New: `test_the_hall_of_still_water_stands_round_its_window`, `test_the_stopped_flood_falls_when_he_is_at_rest`, `test_the_leaps_axe_stands_clear_of_him_and_kindles`, and in `tools/art/test_tilegen.py` `test_the_shipped_still_flood_and_throne_are_fresh` and `test_vorrhallows_ridge_is_arcades_and_not_spikes`.
- Changed: the hall's coordinates in the king's tests, and the scripted climb (above). `test_the_crystal_halls_near_plane_holds_crystal_masses` is the Evercrown's alone now.
- Mutation checks: a dais the king does not know the place of, a rim no one asks for, a flood that never falls, a throne that never goes dark, a blade that never kindles, the old crouch, and the old ridge each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.252; 8.7 says what the arena and the leap are now. `docs/art/zone-prompts.json` and `docs/art/guardian-briefs.json` follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The hall shows what its name says. |
| Art cohesion | 15 | 98 | A landmark, a throne and a drawn backdrop; the Evercrown's ridge still has flat spikes. |
| Bosses | 10 | 99 | The one blow that can't be parried has a tell of its own. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | The king's wish is in the room, and it ends when he weeps. |

## Next

- The Evercrown's ridge: two depth layers of petal and root forms, where flat spikes stand behind the painted bud.
- Skyrend's dive (a held, coiled pose) and her wings as one mass of feathers.
- The Heartwood's and the Haar's walls, one large drawing each.
- The Smelter: a lighter far layer and the ladle's light on what is near it.
- A hit that hides the foe: its dark outline kept through the flash.
- The Everbloom avatar's base, for Sean's approval.
