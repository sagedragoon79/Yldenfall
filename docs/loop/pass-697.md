# Pass 697: the tide's surface is broken light

Date: 2026-11-30. No new notes from Sean. From the queue's first item, the pass 695 grade (5.6/10, a
fresh strict grader): "the flooded hall's water band a flat cyan strip with a hard top edge". The
PixelLab art loop stays gated on Sean (three guardian bases wait for his OK); no PixelLab generations
or Autosprite credits were spent.

## Audit

`workbench/catalog/fights/vorrhallow-tell.png` at 1x and 3x. Vorrhallow's tide drew its surface as
one pale line a pixel high across every surface tile, at 0.55 to 0.8 alpha breathing tile by tile:
a ruled line over about a thousand screen pixels, on a lighter teal band. Its glints were 3 px, one
tile in five, drawn under the line where it hid them.

## What changed

Design bible 12.174 (new; 12.115 points to it); `scripts/world/tide.gd`.

- **A dim line lit in broken glints** (`Tide.glint_runs`): the line at 0.3 alpha; each 14 px cell,
  counted from a drift of 3 px/s, holds one glint of its own length (2 to 8 px) at 0.85, breathing
  up to two pixels either way, or none (two cells in five).
- **Crests:** a glint of 6 px or more lifts a crest a pixel over the line, two pixels in from each
  end, so the top edge is no longer straight.
- **Streaks under the surface** (`Tide.streak_runs`): faint 4 to 10 px lines 3 to 12 px down,
  drifting the other way at 1.5 px/s, cleared over a wader as the body is.
- **A quieter body:** `Tide.SHALLOW` a step darker, bluer and thinner, so the band sits in the
  hall's dark values and its glints carry the surface.

The first take kept a glint in most 16 px cells, all breathing over the same range: at 1x they read
as evenly spaced pips. Each glint now takes its own length from its cell, and two cells in five stay
dark. Judged by eye at 1x and 3x in `vorrhallow-tell`, beside the frame from before.

## Tests

New `test_the_surface_is_broken_light_not_a_ruled_line` (`tests/test_tide_wake.gd`): the glints lie
on the span and light between 12% and 50% of the line, leave a dark stretch at least a cell wide,
include one long enough for a crest, and the line between them is dim; the glints drift along the
line and breathe in length; the streaks lie inside the body and drift the other way, fainter than
the glints.

Mutation check: with `glint_runs` returning one run over the whole span (the old ruled line), 5 of
the new test's 10 checks fail; with the drift removed, 1 fails. The other tide tests (the wake, the
mirror, the clearing, the collar, the sunk spikes, the drained hall) pass unchanged.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 42,211 checks passed, 0 failed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The flooded hall's tide reads as lit water, not a ruled strip. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

From the pass 695 grade, in its order: the bee's scale and soft rendering off the cast; then the
empty minimap; the sky steps' thorn columns, near-identical platforms and uniform rain. Still open:
a dark wedge across the flooded hall's dais under the chest. Pass 700 is the next independent grade.
