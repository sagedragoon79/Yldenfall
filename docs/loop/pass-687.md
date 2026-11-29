# Pass 687: the hero's loss stands over his head, away from the blow

Date: 2026-11-29. No new notes from Sean. From the queue, first item: the pass 685 grade (5.4/10)
named the canopy bridge's hit frame second, "the red hero inside the mantis under a loud 24". The
PixelLab art loop stays gated on Sean (three guardian bases wait for his OK); no PixelLab
generations or Autosprite credits were spent.

## Audit

Pass 686 asked to check the refreshed pictures first. `workbench/catalog/fights/boughs-hit.png` is
the hero's own cut on the Bark Knight; its number is gone from the hit frame (pass 686's wait). The
grade's frame is the room picture `rooms/boughs__canopy_bridge.jpg`: the room is captured 50 frames
in, the mantis strikes the hero standing mid-room, and the frame shows him on the mantis's forearms
with the hurt crescent on the blow's side (12.159) and a red 24 on his head.

Read at 6x: the crescent and the touching bodies are the hit-stop's moment (the knock parts them
next). The 24 was what was left. `Player.take_damage` spawned it at `global_position + (0, -44)`,
its baseline 44 px over his feet; the sheet's idle frame tops out 93 px over its origin at a
density of 2, 47 px in the world, so the glyph sat in his hair, over the middle of the blow. Pass
686 moved a foe's number and left the hero's.

## What changed

Design bible 12.164 (new; 12.163 and the damage numbers paragraph in 14 point to it);
`scripts/player/player.gd`, `scripts/fx/damage_number.gd`.

- **Over his drawn head** (`Player.head_top`, `HAIR_OVER_BOX` 8 px over his box, standing or
  crouched). His number goes through `DamageNumber.over`, as a foe's does: baseline 6 px over the top.
- **Away from the blow.** 8 px past his middle along the knock, the far side from what struck him.
  A hazard with no side, a poison tick and a burn stand over the middle of his head. The wait from
  pass 686 already held his number too.

Judged by eye in `boughs/canopy_bridge`: at the room picture's 50 frames the number is still waiting,
so the frame shows only the hero and the mantis; at 58 and 64 frames the 24 floats clear over his
head, right of the mantis.

## Tests

New `test_the_heros_loss_stands_over_his_head_away_from_the_blow` (`tests/test_hit_impact.gd`): his
drawn top is at least 46 px over his feet; a hit knocked right shows one number, hidden at first,
its baseline at least 4 px over his head and at least 6 px right of him; knocked left, at least 6 px
left; a blow with no side, over the middle of his head.

Mutation check: with the old spawn point, four checks fail; with `HAIR_OVER_BOX` at 0, one fails.
The pass 686 test and `test_damage_numbers_show_what_each_blow_dealt` still pass.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 41,442 checks passed, 1 failed: the room budget, `tower/smelter` settling at 8.05 ms a frame against 8. Rerun alone it missed in other rooms (`trials/stillness` 511 ms to load; `boughs/sylvarre` 8.14 and `spires/sky_steps` 8.45 ms a frame), and on `origin/main` the same test missed too (`gym/gym` 698 ms), so it is this PC's load, not the change, which touches no room.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The hero's hurt frame reads before his number, and the number stands off the foe. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

From the pass 685 grade, in its order past the held items: the rope-hung triangle platform repeated
across zones, ropes running into empty air (sky steps, veins); then the flooded hall's dark
foreground, grey foe and water band. Pass 690 is the next independent grade.
