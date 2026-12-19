# Pass 761: a vine, a limb or a tendril is whole world pixels

**Why this pass.** No new note from Sean. The queue's first item (the pass 755 grade's
guardians) has no unattended part left: it waits on his OK of the PixelLab bases. The second
item is the pass 760 grade's first defect, whose unattended part is the backdrops: "smooth
vector-like vines (the sunlit bough) and tendrils (the veins) behind crisp tiles".

## Audit

Looked at `boughs/sunlit_bough` and `evercrown/veins` at 1x. Three things drew the smooth lines,
each finer than the grain round it:

- `dead_limb` (`tools/art/tilegen.py`), the bare limbs of the boughs' far and mid layers (and the
  Haar's, and the Spires' far crown): one texel at a time along a turning angle, a hairline curve.
- `evercrown_mid`, the hanging and rising tendrils: width and sway changed every texel row.
- `PlankSupports._draw_arm`, the Evercrown shelves' grown arms (bible 12.166): circles of
  fractional radius stamped every half pixel (`draw_circle`), beside a stalk that `BloomStalk`
  bakes a world pixel at a time.

## Fix

- `put_block` sets the whole world pixel (`D` by `D`) a point falls in; `dead_limb` paints with
  it. Six layers were regenerated: `boughs_far`, `boughs_mid`, `haar_far`, `haar_mid`,
  `spires_far`, `evercrown_mid`.
- `evercrown_mid`: the tendril's width, sway, edge and beads step a world pixel at a time and
  hold for a world pixel's rows; the bulb at the tip is blocks. The tones are unchanged.
- `PlankSupports.arm_pixels` gives an arm as cells (cell to tone): the body is the cells whose
  centres lie in the same taper as before, a one-pixel outline round it, the top row lit and the
  bottom row shaded. `_draw_arm` draws the cells and caches them on the arm. `_disc` is gone; no
  support is drawn with a circle. The arm's path, root, reach, rootlets and knot are unchanged,
  and nothing a player stands on moved.

Looked at both rooms at 1x beside the frames from before, and at a 1x sheet of the six layers.
The limbs, the tendrils and the arms now step as the tiles and the stalk do. What I saw and
left: the change is modest at 1x on the thin far limbs (a two-pixel stair on a line two to
eight pixels wide); the boughs' great leaves still have blades dithered a texel fine and a
smooth oval edge; the fog bands are untouched. The grade's point about the guardians' texel
size is the larger half of this defect and still waits on Sean.

## Test

- `test_plank_a_grown_arm_is_whole_world_pixels` (`tests/test_plank_supports.gd`, 8 checks):
  the cells are whole, the outline closes round the body, the lit row is the top row, four
  tones, the top edge steps, no `draw_circle` in the script, the bible says so.
- `tools/art/test_tilegen.py` (125 checks, two new): a limb painted on a blank layer, and the
  whole of `evercrown_mid`, have no split world pixel; the tendrils keep their five tones.
- Mutation checks: the limb painted with `put` again fails the Python guard ("the world pixel
  at 682,222 is split"); the arm's top row painted as body fails one check of the Godot test.

## Bible

New section 12.186, "A vine, a limb or a tendril is whole world pixels".

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Limbs, tendrils and arms share the tiles' grain; the great leaves and the guardians' texel size are open. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The pass 760 grade's second defect (the queue's next item): how far out the camera is, and
  how much of that is the workbench's whole-room pictures.
- The boughs' great leaves (`leaf_shape`): blades dithered a texel fine, a smooth oval edge.
- The pass 760 grade's fifth defect: the core's beam, a tell on the guardian itself, a larger
  hit in the Kettleforge.
- Still open: the crystal spikes' marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms
  room budget (pass 746); the 13th palette ramp, waiting on Sean (pass 740).
