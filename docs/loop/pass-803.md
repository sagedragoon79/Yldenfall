# Pass 803: a vault's side is not a ruled line

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defect of the
pass 802 grade: the terrain is cut by ruler-straight 45-degree diagonals, which the vaults of passes 801 and 802 brought.

## Fix

- **Every ceiling diagonal of three haunches or more is broken** (`BrokenSoffit`), in the eight zones whose flat roofs are.
- **Laid stone comes down in corbels:** level steps on the wall's own courses, small and large by turns, up to 40 px high, with a
  sheer face and here and there a block gone from the foot.
- **Bark, earth and crystal come down in burls,** with a frayed edge between them.
- It is dressing, as the roofs' pieces are: no collision, under every actor, as deep as the headroom allows, and never over a door,
  water, wind or a foe's perch. Hearthroot's vaults stay whole.
- No PixelLab generations.
- Before and after: `shots/pass-803-vaults.png`, the old on the left and the new on the right.

## Tests

- `tests/test_broken_soffit.gd`, three new tests: no long ruled stretch in any zone, corbels of uneven widths that end on their courses,
  and the headroom, perch, collision and kept-zone rules. The perch test found a bug as it was written: a wide corbel measured
  the room at its two ends only, and hung over a foe in the middle.
- Mutation checks: no run long enough, no headroom rule for corbels, corbels all of one size, no fray, short runs broken too, and
  every zone broken each failed. The fray and the zones passed at first, and their checks were tightened.

The result of the full local suite is in the pull request.

## Bible

New 12.225.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; Polesend and the arenas are still level. |
| Art cohesion | 15 | 98 | Vaults break in their zone's own stone and bark; the wall's field is still one repeated tile. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | The same two meshes a room, built once at load. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The wall's field: large pieces of several tiles (great blocks, a buttress, a root as thick as the hero) over the repeated tile.
- The Vorrhallow wall crystals, chunkier than Thane Vorrund's: redraw them at his density.
- Guardians' arenas that look like ordinary corridors (Thane Vorrund's, the Drowned Warden's).
- Polesend: a level floor, and its people in a line.
- The same light shafts in nearly every zone, with no opening above them.
