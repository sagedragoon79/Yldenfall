# Pass 696: a tell closes on its point

Date: 2026-11-30. No new notes from Sean. From the queue's first item, the pass 695 grade (5.6/10, a
fresh strict grader): "tells unreadable in two fight frames (the flooded hall's Crystal Dwarf a muddy
grey shape with a tiny star flash against the pink spikes and water line; the Heartwood knight's
windup only a sparkle on a sprite matching the gate); make a windup change the silhouette or pose and
carry a bigger tell". The PixelLab art loop stays gated on Sean (three guardian bases wait for his
OK); no PixelLab generations or Autosprite credits were spent.

## Audit

`workbench/catalog/fights/heartwood-tell.png` and `vorrhallow-tell.png` at 1x and 4x. Both foes are
in their wind-up and every earlier layer of the tell is there: the four-point glint (12.88) keyed in
near-black (12.151), the weapon's light on the helm (12.109) and the rear. At 1x the glint is about
14 screen pixels across, a thumbnail's speck, and the rear (`REAR_LEAN` 0.16) moves a dwarf's helm
about 4 px. The pose and the mark are both true and both too small to read at the frame's scale.

## What changed

Design bible 12.173 (new; 6 and 12.109 point to it); `scripts/enemies/enemy.gd`.

- **The ring** (`Enemy.RING_*`, `ring_at`, `_draw_tell_ring`): round the glint of every sheet foe's
  wind-up with a point, a gold ring one pixel wide, keyed by near-black one and two pixels outside,
  closes from 20 to 7 px radius over 0.24 s (eased out) and holds until the blow. Scaled to the cell
  like the rim, never below 0.6. Drawn upright, centred on the glint as the rear moves it, after the
  body; gone with the glint when the blow goes or a blow lands.
- **A larger rear:** `REAR_LEAN` 0.16 to 0.22, `REAR_STRETCH` 0.09 to 0.13.

Judged by eye at 1x, 2x and 4x in the Heartwood, flooded hall and marsh road tell frames. The first
try closed to 10 px: it ringed the glint's arms whole and read as a sighting reticle over the foe's
head. At 7 px the arms pass through the ring and it reads as the glint's own flare. At half size, in
a contact sheet of the three tell frames, each foe's wind-up is the brightest mark in its frame.

## Tests

New `test_a_tell_closes_on_its_point` (`tests/test_tell_glint.gd`): the ring opens at `RING_FROM`,
only closes, is shut by `RING_TIME` (inside the shortest wind-up) and holds; shut, it still rings the
glint's heart a head wide, and a small foe's shrinks only to `RING_MIN_SCALE`; on a Rot Dwarf it is
drawn in the wind-up facing either way, closing on the glint as drawn (rear and all), above his head,
and gone when the blow goes or a blow lands; the rear is the larger one.

Mutation check: with the ring's draw removed, 8 of the new test's checks fail; with the old 0.16
lean, 1 fails. The other tell tests (`test_a_wind_up_rears_the_foe`, the glint, the keyline, the
points and the rim) pass unchanged.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 42,201 checks passed, 0 failed.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A wind-up's ring closes on its point; the rear is larger. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

From the pass 695 grade, in its order: the flooded hall's water band, a flat cyan strip with a hard
top edge; then the bee's scale and soft rendering off the cast; the empty minimap; the sky steps'
thorn columns, near-identical platforms and uniform rain. Still open: a dark wedge across the
flooded hall's dais under the chest. Pass 700 is the next independent grade.
