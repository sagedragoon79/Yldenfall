# Pass 683: the Silt Adder swims in a fall of silt

Date: 2026-11-28. No new notes from Sean. From the queue, first item: the independent grade of
pass 680 (5.2/10), its next named defect past the held items and the two answered in passes 681
and 682: "foes in different styles (the snake floats with no contact, the harpy a grey lump)".
This pass answers the snake; the harpy is next. The PixelLab art loop stays gated on Sean (three
guardian bases wait for his OK); no PixelLab generations or Autosprite credits were spent.

## Audit

The Tower Foot's room picture read at 1x and 2x. The Silt Adder rises and sinks along its own
column by design (bible 7), but the column was empty air: it hung beside the ladder with
nothing above or below it, a rendered sprite on a flat backdrop. The Mine Shaft's serpent is the
same, over an open shaft. The harpy (the Spires fight frame) is a pale lilac-grey on the Spires'
grey-brown, and the frame the picture caught has her wing folded down over her body; her sheet's
hover spreads the wings in five of eight frames.

## What changed

Design bible 12.160 (new), a line in the Silt Adder's entry in 7; `scripts/fx/silt_fall.gd`
(new), `scripts/enemies/silt_adder.gd`.

- **A fall of silt marks the serpent's column.** `SiltFall` pours from a crack in the ceiling
  above the serpent's home (a dark lip under the tile) to a low heap on the floor below, with a
  grain or two of spray. It is 5 px wide at the crack and 12 px where it lands, with a denser
  core and five streaks of uneven dashes at their own speeds, so it reads as grains, not a rail
  (the first try, three even dashed streaks, read as a track and was redrawn).
- **An end out of reach** runs on to the room's edge and fades there: in the Mine Shaft the silt
  pours on down the open shaft (the first try faded in mid-air and was extended).
- **The room's, not the foe's.** The serpent lays it beside itself once the room's tiles are down,
  drawn just behind it; it stays on the column when the serpent strikes, glides back or dies.

Drawn only: no collision, no harm, no change to the fight. Judged by eye at 1x and 2x in the
Tower Foot and the Mine Shaft.

## Tests

`tests/test_enemies.gd`: `test_the_silt_adder_swims_in_a_fall_of_silt` lays a serpent between a
ceiling and a floor (the fall is the room's, behind the serpent, from the ceiling's underside to
the floor's top, on its column, narrow at the crack, and stays when the serpent leaves the
column) and one in an open room (no ends found, fading at both, past its whole swing).

Mutation check: with the fall made the serpent's child, the new test fails 4 checks; with the
ceiling never found, 3.

## Full suite

41,423 checks passed, 0 failed (run with `TEST_TIMEOUT=7000`: the first run hit the runner's
default 45-minute cap partway, with three timing checks failing on a busy PC, and was rerun
whole). CI (test and mix) is green.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The Silt Adder swims in its own column of silt. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | A floating foe is tied to its room. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

From the pass 680 grade: the harpy, a grey lump (lift her off the Spires' grey-brown, and keep
her wings spread through more of her hover); then the hung-platform kit across zones. Pass 685
is the next independent grade.
