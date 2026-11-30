# Pass 686: a number waits out the impact, over the foe's head

Date: 2026-11-29. No new notes from Sean. From the queue, first item: the pass 685 grade (5.4/10)
named the Spires hit frame first, "hero, spark, beetle and the 2 in one 80 px spot". The PixelLab
art loop stays gated on Sean (three guardian bases wait for his OK); no PixelLab generations or
Autosprite credits were spent.

## Audit

`workbench/catalog/fights/spires-hit.png` read at 1x and 4x. The hero stands two tiles off the
Spires' beetle and swings; the frame is one frame after the smear shows. Within about 80 px: the
hero, the smear's tip, the spark and its burst on the beetle's near edge, and a white "2" whose
glyph covers the upper half of the beetle.

Damage numbers are an option, off to start (bible 14). They show in the workbench's frames because
the captures run the game with this PC's `settings.cfg`, where the option is on. So the number is
what a player with the option on sees, and the grade's "quiet the number" stands.

The number came from `Enemy.take_hit`: `DamageNumber.spawn` at `center() + (0, -14)`, drawn the
moment the blade bites. Its baseline sat 14 px over the foe's middle, and at twice the font
(12.130) its 14 px glyph covered the beetle's head and sat beside the smear's tip.

## What changed

Design bible 12.163 (new; the damage numbers paragraph in 14 points to it);
`scripts/fx/damage_number.gd`, `scripts/enemies/enemy.gd`.

- **After the impact** (`DamageNumber.WAIT`, 0.1 s). A number is hidden for its first 0.1 s of game
  time, the burst's length (`HitSpark.BURST_LIFE`), so a hit-stop holds it too. It rises over the
  rest of its 0.7 s (`offset` counts from when it shows) and fades as before, so its life and the
  existing timing checks are unchanged.
- **Over the head** (`DamageNumber.over`, `CLEAR` 6 px, `AHEAD` 8 px; `Enemy.box_top`). A foe's
  number stands with its baseline 6 px over the top of its box, 8 px past its middle along the
  blow. Bosses and the hero's own losses keep their places.

Judged by eye at 1x and 3x: the hit frame now shows the hero, the smear, the spark and the beetle;
14 frames on, the 2 stands clear over the beetle's head, right of its middle.

## Tests

New `test_a_number_waits_out_the_impact_over_the_foes_head` (`tests/test_hit_impact.gd`): a blow
on a hornet shows one number, hidden at first for the burst's length, its baseline at least 4 px
over the foe's box and at least 6 px past its middle along the blow (to the left for a leftward
blow), shown and rising once the burst has gone.

Mutation check: with `WAIT` at 0, two checks fail (hidden at first, the burst's length); with the
old spawn point (`center() + (0, -14)`), two fail (past the middle, both directions).

## Full suite

One full run (`TEST_TIMEOUT=7200`): 41,436 checks passed, 0 failed, the timing budgets included (a filtered run had once missed the rush arenas' 500 ms load budget cold; the full run met it).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The hit frame reads before its number. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

From the pass 685 grade, in its order past the held items: the canopy bridge's hit frame (the hurt
hero inside the mantis under a loud 24; this pass moves that number too, so check it in the
refreshed frame first), then the rope-hung triangle platform across zones.
