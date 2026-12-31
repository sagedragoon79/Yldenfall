# Pass 862: the wave's warning wears the trident's gold

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 861 grade's weakest frame is the Heart's body, which waits for his pick of the core's base. Its second defect needs no approval: the outlines that warn of the Drowned Warden's wave are the color of the waterline and foam, so they "could be a wave already passing", and a still shows neither direction nor time.

## Audit

| What a player needs | Before |
| --- | --- |
| To tell the warning from water | open air under it (12.286), but a crest in the wave's own foam white |
| Which way the wave goes | small lips, 9 art pixels long, lost in the rim |
| How soon it comes | flecks that climb; the crest itself never changed |

## Fix

- **Gold.** The crest, its flecks and the dive line wear the tell's gold, the same as the trident's rim. The foam on the ground, the splashes and the wave stay cyan and white.
- **Heat.** The crest goes from gold to a hotter, paler gold and thickens a little over the tell.
- **Barbs.** Each lip throws a barb 17 art pixels ahead, thick at its root and thin at its tip.

Only the painted strip changed (`tools/art/wavegen.py`). Height, run, damage, reach and timing are the same.

Before (left) and after (right), and the second wave's mark beside a real wave (bottom): `shots/pass-862-warden-gold.png`.

The first barbs fell too steeply and closed on the rim below, so they read as humps. A bright front running down the crest was considered and not built, because a player would jump the front and not the wave.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_warden_arena.gd`: `test_the_waves_warning_is_gold_and_water_is_not` and `test_the_waves_warning_points_the_way_it_goes`.
- Mutation checks: the strip in cool colors, a strip that never brightens, and one laid backward. Each failed its own test.

The result of the local suite is in the pull request.

## Bible

New 12.287; 8.10 and 12.286 point to it. The Warden's guardian brief says what the tell looks like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The wave's warning is gold and points; only water is the color of water. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The Heart's ring could pass for a shield, and nothing shows how soon it fires.
- Struck foes: the Boughs' knight merges with its cream sapwood shards, and the Smelter's dwarf is one tan value.
- Foes lost in like-valued rooms (the Flooded Hall, the Threshold): a quieter backdrop behind the lane.
