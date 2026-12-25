# Pass 792: nothing is a bare shape

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) still waits on PR 870, and three guardian bases already wait for Sean. Next in line were the other
shapes the pass 790 grade read as unfinished: the Throne Hall's flat blue panel, the Deep Roots' plank door, the Sunlit
Bough's square stump under big flat leaves, and the Storm Ledge's clipped clouds.

## Fix

- **The blue panel was the water-clock**, a rectangle drawn in code. It is painted now: tarnished bronze, a stopped dial,
  and the flood seen through the glass. The water still falls with Thane Vorrund's life.
- **The plank was a Copper key door.** All five key doors and the sky gate were the same rectangle in other colors. Each
  is now its own painting in a stone frame, with its mark on a plate.
- **No limb is sawn off.** The Sunlit Bough's stump was a limb that started in open air. So did every limb of the Boughs'
  and the Haar's layers. All are seated past the layer's edge now. The Boughs' near limbs have bark, light and shade, and
  sprays of smaller leaves. The Haar's moss beards, which hung beside their limbs, hang from them. The Heartwood's far
  fibres, which ended square, run out to a splinter.
- **A cloud is one mass**, with uneven puffs, one light, and its own belly, in the Spires and the Boughs.
- PixelLab: 45 generations on the subscription, no credits. Before and after: `shots/pass-792-shapes.png`.

## Tests

- `tests/test_doors_and_clock.gd`: each door's picture, height, frame, colors, and mark; the clock's water, and that the
  full picture differs from the empty one only in the glass.
- `tools/art/test_tilegen.py`: a cloud in one piece with a stepped foot (the old ones were level along 60% to 98% of it,
  the new ones along 18% to 58%), boughs seated at an edge, twigs that taper, and fibres that end in a point.
- Mutation checks: one picture for every door, a clock that never drains, a cloud cut flat, a bough in open air, and a
  square fibre. Each fails its test.

The result of the full local suite is in the pull request.

## Bible

New 12.214; 4.5's key doors and 8.7's water-clock follow it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | The four named shapes are gone; the Evercrown gate, the seals, and the small foes are still flat. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The townspeople, evenly spaced: group them around something they do.
- The small foes lack threat (the Source Hall's knight is one teal tone).
- No more guardian bases until Sean answers on the three that wait.
