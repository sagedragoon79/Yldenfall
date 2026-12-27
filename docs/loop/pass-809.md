# Pass 809: the mark for the Warden's wave is one run of foam, and he shows his face as he raises it

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defects of the
pass 808 grade: the mark that warns of the wave, and the wind-up that hides the Warden's face.

## Audit

| What | Before |
| --- | --- |
| The mark's crests | one small curl stamped every 32 px |
| Its line | sampled every 16 px, so a stretch hung up to a tile past a step's edge, and drawn 5 px over the surface |
| On a step's face | a pale bar inside the stone |
| His wind-up | both fists in front of his helm, his eye covered in three of its six frames |

## Fix

- **One low run of foam**, painted by the wave's own script: six unlike swells, streaming the way the wave will go and swelling through the tell.
- **It lies on what the wave runs over.** Each stretch ends on the face of the step it meets, the water climbs the stone between, and the last ends on the wall.
- **The wind-up is recut** from the clip's own frames: one body with his face clear and his near fist at his chest, and only the arm with the trident goes up.
- No timing, reach or damage changed. No PixelLab generations.
- Before and after: `shots/pass-809-wave-tell.png`, the old at the top.

## Tests

- `tests/test_warden_arena.gd`, three new: the mark's stretches meet end to end on what the wave climbs, both ways, and end at a wall; its foam is
  unbroken, grows, stays under 10 px and repeats nowhere; his eye is seen in every frame of the wind-up and the trident only goes up.
- Mutation checks: a run sampled every 16 px again, the old sprite sheet, and eight equal swells each fail their test.

- `test_a_guardians_mark_is_light_with_a_falloff_not_a_box` held all marks to `TellMark`'s line. The Warden's wave is its one exception now, in the test
  and in bible 8.0: his mark is held to have no bar and no box instead.

The result of the full local suite is in the pull request.

## Bible

New 12.231. 8.10, 8.0 and 12.218 say how the wave is marked now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The wave's mark is in the wave's own hand; the Boughs' leaves and the clouds are still at twice the hero's grain. |
| Bosses | 10 | 99 | The Warden's wave is read from one line, and his face from the first frame; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The plaza's city: towers with a lit side and a shadow side, broken rooflines, haze between planes (`crag.py`).
- The Spires' distance: cooler and lighter, half the towers, purple kept for the decks.
- Skyrend's wings: one mass in two or three feather groups, and one warning color for his strike zone.
- The plank over the Wellspring crosses the Warden's helm.
