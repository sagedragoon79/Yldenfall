# Pass 690: the flooded hall's foot is drowned columns, not spikes

Date: 2026-11-29. No new notes from Sean. From pass 689's Next and the queue's first item: the pass
685 grade (5.4/10) named "the flooded hall's dark foreground, a grey foe, the water band at the
hero's feet". This pass takes the foreground; the independent grade follows the merge. The PixelLab
art loop stays gated on Sean (three guardian bases wait for his OK); no PixelLab generations or
Autosprite credits were spent.

## Audit

`workbench/catalog/fights/vorrhallow-tell.png` and `rooms/vorrhallow__flooded_hall.jpg`: along the
frame's foot stand dark pointed shards, 12 to 34 px tall, and two crystal mounds with shards up to
60 px. Vorrhallow drew the Evercrown's near layer (`FORE_KIND` "crystal"). The hall's own floor
carries spike traps (`^` in `flooded_hall.room`), so a row of dark points in front of the flooded
floor reads as more of them, and the crystal is the Evercrown's matter, not a drowned hall of pale
columns. Measured with the new point check: 65 world columns of the old fringe end in a point.

## What changed

Design bible 12.167 (new; the broad-masses line of 12.127 points to it); `tools/art/tilegen.py`,
`assets/bg/vorrhallow_fore.png`.

- **`FORE_KIND` "flooded"** for Vorrhallow. The Evercrown keeps its crystal.
- **The fringe** (`_fore_flooded`): broken stumps of the hall's columns, 12 to 20 px wide, broken
  off in a 2 to 4 px slant with a ragged edge, lit along the break, the west edge and the flutes of
  the west half (`_fluted`).
- **The near mass** (`_mound_flooded`): a column shaft 26 to 34 px wide rising 54 to 64 px, in drums
  with a dark joint and a lit top between them, its break slanted with a bite out of it; a shorter
  stump beside it under the fringe's top, a slab fallen askew at the far foot, the silt banked over
  their feet.
- **The near water** (`FLOOD_LINE`, 8 px over the band): a lit line, broken every fourth pixel,
  across every stump and shaft.

Judged by eye at 1x and 3x on a grey card and in `vorrhallow/flooded_hall` at two spots. The first
shaft had no flutes and read as a stack of crates; a bite out of a short stump's break left two
spikes, so only pieces 24 px or wider are bitten and a stump's slant was cut from 3 to 7 px to 2 to
4. Only `vorrhallow_fore.png` changed (every zone's foreground was rewritten and compared; the other
nine are byte for byte the same).

## Tests

New `test_the_flooded_halls_foot_is_drowned_columns_not_spikes` (`tools/art/test_tilegen.py`): the
hall is "flooded" and the Evercrown "crystal"; no column of the hall's foot ends in a point (its top 3
px over the tops 2 px to both sides) or stands up as a stake; the water's line is lit on at least
half the columns of stone 8 px over the band; each mass is fluted (three or more lit runs across
eight or more rows over the fringe); and the point check finds the old crystal fringe's tips.

Mutation check: the crystal fringe and mound back, 65 pointed columns; no water line, lit on 51 of
345; no flutes, 0 fluted rows; the old timber stubs, 9 pointed columns. Each fails. All 121 tilegen
checks pass.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 41,491 checks passed, 1 failed, a timing budget in a room this
pass does not touch (`gym/gym` loaded in 511 ms against 500). Rerun on its own, the test passes (3
checks).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Vorrhallow's foot is its own drowned stone, not the Evercrown's spikes. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

The independent grade of pass 690 follows this merge; its top unheld defect is next. Still open from
the pass 685 grade: the flooded hall's grey foe and the water band at the hero's feet, and a dark
wedge across the hall's stepped dais under the chest (seen in this pass's room pictures).
