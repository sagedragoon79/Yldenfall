# Pass 874: a warning is made of what the blow will break

**Why this pass.** No note from Sean, here or on the remote workbench. First on the pass 873 grade's list is the Heart's body, which waits for Sean's pick. Second: every gold warning is "thin line art that reads as interface".

## Audit

| Warning | Before |
| --- | --- |
| A spike to come (the Crystal Dwarf, Thane Vorrund, the avatar, the Heart) | An even gold line round a clear shade, the same shape six times along a ruled bar |
| The Heart's burst | A clean gold polygon with gold needles inside it |
| The Warden's wave | A smooth gold curl with two thin strokes inside |

## Fix

- **A spike to come is a plume of dark earth** with a torn edge that catches the gold, and no two in a line are alike.
- **The floor heaves at its foot**: two slabs in the zone's own tones, with the gold under them.
- **The ruled bar is a split** under Thane Vorrund's burst and the Heart's, exactly as wide as the blow.
- **The Heart's shell is breaking**: shards of earth along its edge, and dust that runs out to it.
- **The Warden's outline is foam** that hangs in fingers under the crest, with drops thrown off it.

The first full run found the avatar's fight over its frame budget, 22 ms at the 99th percentile against 16.6: it lays up to 26 spikes at once, each built again every frame. A spike's warning is now built only as its light climbs a step (11 ms).

No damage, reach, tell or timing changed. Before (left) and after: `shots/pass-874-breaking-ground.png`.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_tell_glint.gd`: `test_a_spike_to_come_is_earth_and_not_a_drawing_of_a_spike`, `test_the_floor_heaves_where_a_blow_comes_up` and `test_a_spikes_warning_is_built_only_as_its_light_climbs`.
- New in `tests/test_heart_arena.gd`: `test_the_bursts_shell_is_breaking_earth`.
- New in `tests/test_warden_arena.gd`: `test_the_waves_outline_is_torn_foam`.
- Changed to the new rule: eight older tests that read the clear shade, the ruled bar, or a part count that is now different at each place.
- Mutation checks: an edge with no gaps, slabs that never rise, a shell with no shards, and the old wave outline. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.299. 12.288, 12.291 and 12.292 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Warnings belong to the room they stand in. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The ruled lines left under Thane Vorrund's leap, the avatar's drive and the Likeness's heavy blow: `TellMark.split_parts`.
- The cracked king's dark glass and robe sink into the rubble behind him: clear it (`kings_hall.py`, `FALLEN`).
- The Thorn Yard, "a flat box room": break the rectangle, one large landmark, a shaft of light.
- The Sky Steps' evenly stamped thorns: three or four varied clumps.
