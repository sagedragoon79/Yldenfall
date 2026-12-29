# Pass 832: the Sky Steps' ledges are floors of broken towers

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grades of passes 830 and 831 name the Sky Steps the weakest frame.

## Audit

| What | Before |
| --- | --- |
| Landmark | a belfry made of brick tiles, no larger to the eye than the ledges round it |
| Ledges | eight, evenly scattered, on alike slabs, each on its own purple keel |
| Cliffs | two straight walls, each with an even column of 26 thorn pods |
| Grass and undersides | saturated leaf green and magenta, brighter than the hero |
| Frame cost (found on the way) | the heaviest room: every pod drew some two hundred rectangles again each tick |

## Fix

- **A great belfry is the landmark** (`GreatBelfry`), 225 px tall, its cracked bell still hung over a watchfire. You walk under it.
- **The ledges are floors of two broken towers** (`BrokenTower`), one torn loose on its rock, one standing on its island. One slab drifts alone; the rest of the air is empty.
- **The stair's foot** climbs from the ground to a broken end, and what fell from it lies beside it.
- **The cliffs step in and out**, with a bramble of two canes and pods that are shut here and there.
- **Calmer grass and undersides**, in every room of the Spires.
- **A thorn pod is baked once.** The room's frame takes about 3.7 ms alone, against 7.0 at pass 830.
- **A room of the Spires plans its keels once.** It planned them twice, the first time only to learn which cells float, and that took about 120 ms of the Sky Steps' load. The room loads in about 350 ms, where the suite had it at 525, past the budget of 500.
- **The workbench photographs a tall room from a spot of its own** (`VIEWS` in `capture_all.py`), so a landmark isn't cut off.
- **What was played is kept**: the purse, its decks, the last leap, its veil and both doors are cell for cell where they were.

Changed by eye: the towers were first drawn in code from the zone's wall drawing. They read as flat stepped pyramids beside the painted belfry, so both are painted too.

Found by the first full run of the suite: the great island's belly hung a row too low over the drifting slab, so the leap to the west tower had no headroom and nothing past the room could be reached. A scree against the east cliff also put the hero's head in the thorns. The belly lies to the east now, and the low knoll is back where it was.

PixelLab: 175 generations (subscription), seven pictures, three kept. The first four belfries came out a third too small, because PixelLab leaves a margin round what it cuts out itself. A flat blockout on a green key, with the background kept, held the size at the first try, three times.

Before and after: `shots/pass-832-sky-steps.png`.

## Tests

- New: `test_the_great_belfrys_fire_burns_and_can_be_held`, `test_thorn_a_cliffs_bramble_is_uneven`, `test_thorn_a_pod_is_baked`, and in `tools/art/test_tilegen.py` `test_the_shipped_belfry_and_towers_are_fresh`.
- Changed: `test_the_sky_steps_hang_round_one_great_ruin` asks for the belfry on its island, four ledges that are tower floors, and cliffs that step with no gap in their thorns. `test_plank_a_spires_deck_floats_on_a_keel` counts only the decks that are no tower's floor.
- Mutation checks: the old room, towers that back no ledge, a fire that never flickers, a second cane that never wanders, no shut pods, and a pod baked out of place each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.251; 12.241 and the Spires' account in 3.3 point to it. `docs/art/zone-prompts.json` describes the room as it is.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The climb goes up through buildings, toward one light. |
| Art cohesion | 15 | 98 | Three painted ruins; the Heartwood and the Haar still scatter tiles. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | The heaviest room costs about half what it did. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Small foes at the rock's own value (the Evercrown's grey knights and mauve crawlers): a lighter band, one rim light, larger silhouettes.
- Thane Vorrund's leap tell and Skyrend's dive.
- The Heartwood's and the Haar's walls, one large drawing each.
- The Spires' other lone ledges: the Fallen Bridge, the Broken Shrine and the Spire Stair.
- The Everbloom avatar's base, for Sean's approval.
