# Pass 815: the updrafts are rising air, and the Crystal Dwarf stands off his hall

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue: the pass 814 grade read the Drift Well's
updrafts as "flat, hard-edged purple panels with white specks and level bars, like an overlay error", and its Crystal Dwarf as "purple on purple".

## Audit

| What | Before |
| --- | --- |
| Air | one violet wash in 4 px strips, the hall's own hue, with three level bars and a ruled line up the middle |
| Source and head | none: it faded at both ends |
| Motes | about one to every 380 square px, straight up, with a 4 px tail |
| Crystal Dwarf | dark steel under a violet cast, a magenta glow behind him, on a wine wall |

## Fix

- **Rising air** (bible 12.237): strands in four cool tones wind up from a broken seam in the floor, tear at both sides and break up at the head.
  `DriftAir` and `shaders/drift_air.gdshader`.
- **Motes**: under half as many, on winding paths, with tails under them.
- **The Crystal Dwarf**, in the Evercrown only: a cold pale glow, and a corruption cast that lifts and cools his steel. Vorrhallow's are unchanged.
- **Changed by eye**: the first strands were wide and grey and read as waterfalls. The dwarf was first lifted by a gamma, which also greyed his
  dark keyline, so he is lifted by a gain.
- **Changed after the grade.** The independent grade of the first draft (6.3) read the strands as "water, hair or kelp", the loudest shapes in the
  room, with no source. They are half as strong now, thinner and straighter, they fade over a longer head, and the light over the seam is larger.
  The graded pictures show the first draft.
- Nothing changes in play. No PixelLab generations.
- Before and after: `shots/pass-815-rising-air.png`.

## Tests

- `tests/test_movement.gd`: four `test_drift_` tests replace the one that held the old column: no ruled edge, it rises from a bright foot, the
  shader and the script agree, and the motes rise from a broken seam.
- `tests/test_foe_glow.gd`: the Crystal Dwarf stands off the Evercrown.
- Mutation checks: a filled box, air and motes that fall, an unbroken seam, and the dwarf's old light and cast each fail a test. A side that is
  only straighter, with the strands still moving across it, passes.

The result of the full local suite is in the pull request.

## Bible

New 12.237. 12.16 is marked as replaced, and 8.9 describes the new look.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged in play; the Crystal Dwarf reads in the Evercrown. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The updrafts match the painted falls; rooms are still boxes with borders of one width. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | One shaded rectangle a pocket, for some 250 plain ones before; each mote's tail costs a few more. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rooms as boxes with borders of one width and right-angled corners: vary the edge's depth, cut the corners, add large pieces that break the outline.
- The dead black mass in the Drowned Market and Polesend.
- Hits: a larger, brighter slash arc, no brown ring, the foe pushed clear.
- Spikes like a white comb in every zone.
