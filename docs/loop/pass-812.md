# Pass 812: a fall has a source, a shape and a foot

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue: the last three grades name the amber
fall as a hard-edged slab and the Drowned Market's waterfall as a straight-sided box.

## Audit

| What | Before |
| --- | --- |
| The shape | the full width of its cells from top to bottom, both sides nearly straight |
| The source | the amber fall started as a box of pool in the roof, the market's under a ruled line, the stair's at a dry floor's edge |
| The foot | a boil exactly as wide as the sheet; dry floor beside it |
| The light | none on the stone near it |

## Fix

- **Ropes** (`FallSheet.span`): water parts into unequal ropes that join lower down, with a veil between. Honey thins and spreads again.
- **Round**: each rope is lit from the upper left. A shader (`shaders/fall.gdshader`) puts the baked sheets together in the liquid's six tones.
- **Source and foot**: a broken mouth or a feeding stream, foam on the corners it falls past, water running off over open floor.
- **Light**: every fall is a source for the room's lights.
- **Changed after the grade.** The independent grade of the first draft (6.1, a different grader) still read the honey as a wooden post and the
  market's fall as straight-sided. Honey has a bright core and clear edges now and thins more, the outer ropes of water hang in from the sides,
  the mouth is an arch, and mist lies over the pit's edges. The graded pictures show the first draft.
- Pushing, freezing and slowing are unchanged, and the ropes stay in the fall's cells. No PixelLab generations.
- Before and after: `shots/pass-812-falls.png`, the old at the top.

## Tests

- `tests/test_falls.gd`, five new: water parts and joins, honey thins, the ropes stay in their cells, the shader agrees with the sheets, and the
  amber fall comes out of the roof. Four are extended or rewritten for the new sheets.
- Mutation checks: ropes at full width from the top, ropes of one size, honey that doesn't thin, the box of pool in the roof, and no
  runoff each fail a test.
- The Waterfall Stair averages 2.2 ms a frame in the headless frame-time test. Headless runs don't draw, so that leaves out the shader's cost.

The result of the full local suite is in the pull request.

## Bible

New 12.234. 12.208 and 12.233 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The falls match the painted rooms; the Taproot Vault, the Wellspring and the Roost do not yet. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | One rectangle a fall. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Taproot Vault's trunk, a flat cutout before the painted roots (`rootwork.Limb`).
- Rooms as rectangles cut into black: vary the wall's thickness, break the corners with large roots and overhangs.
- The Boughs' backdrop: flat repeated conifers, a tone seam at mid-height.
- The Wellspring's flat rectangles and the Roost's hard-edged clouds and rocks (`crag.py`).
