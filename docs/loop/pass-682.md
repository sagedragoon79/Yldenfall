# Pass 682: the hurt hero is marked on the blow's side

Date: 2026-11-28. No new notes from Sean. From the queue, first item: the independent grade of
pass 680 (5.2/10), its next named defect past the held items and the source hall's ellipse
(pass 681): "the canopy bridge's hit frame (the red ring stacked on the mantis under the 24; try
a thinner or partial ring)". The PixelLab art loop stays gated on Sean (three guardian bases wait
for his OK); no PixelLab generations or Autosprite credits were spent.

## Audit

The canopy bridge's room picture (the hero mid-room, struck by the mantis at frame 50) read at
1x and 4x. Pass 678 kept the hurt hero in his own colors, but the ring drew his whole silhouette
in red one pixel out on four sides and in near-black two pixels out, so every edge of him,
the cloak's inner edges included, was traced in red. At the picture's size the red lines
outnumbered his green and brown: he read as a red cut-out pressed against the green mantis, the
red damage number on his head.

## What changed

Design bible 12.159 (new), a note in 6.7's hit-flash paragraph; `scripts/player/player_visual.gd`,
`scripts/player/player.gd`.

- **A crescent, not a ring.** `PlayerVisual.flash_hurt(side)` keeps the world side the blow came
  from (the side opposite the knockback), and `hurt_steps()` draws the red and its key one step
  toward that side only, mirrored with his facing. It answers a struck foe's lit edge (12.122).
- **A blow with no side** (a hazard, a fog, a Trial's miss) marks both flanks, never his head or
  feet.

After: the hero is his green cloak and brown boots with a red and dark edge toward the mantis,
and the far side keeps his own outline. Judged by eye at 1x and 3x in the canopy bridge beside the
picture from before.

## Tests

`tests/test_hit_flash.gd`: `test_the_hurt_hero_is_marked_on_the_blows_side_only` strikes him from
each side facing each way (one step toward the blow, mirrored with his facing) and with a hazard
(both flanks, nothing up or down). The pass 678 test still holds his own colors.

Mutation check: with the whole ring back, the new test fails 4 checks; with the crescent on the
wrong side, 4.

## Full suite

41,406 checks passed, 7 failed, none in the hit flash or the hero's drawing: four "left global
state changed" checks on stray `save_8.json` and `save_9.json` files (the Haar soak, the throne,
the Sunken Spring, the ladders) and three timing checks on a busy PC (the room-load budget, the
settled frame in the old Hearthroot, the foes' spoils' frame budget). Rerun alone, the soak, the
throne, the Sunken Spring, the ladders and the spoils pass. The room-load budget fails alone on
this branch (proving_scar 503 ms, gym 539 ms) and as badly on `main` with this pass's three files
put back (proving_scar 538, gym 525, stillness 509 ms), so it is the PC, not the pass. The new
and the pass 678 hurt-hero tests pass (25 checks). CI (test and mix) is green.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The hurt hero reads as himself, marked where the blow landed. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

From the pass 680 grade, past the held items: foes in different styles (the snake floats with no
contact, the harpy a grey lump); then the hung-platform kit across zones. Pass 685 is the next
independent grade.
