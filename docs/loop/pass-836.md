# Pass 836: the Heartwood's walls are one drawing of roots

**Why this pass.** No note from Sean, here or on the remote workbench. It is in the top item of the queue: the pass 835 grade lists terrain masses that are "near-black or visibly tiled, the Heartwood's bark worst", and most grades since pass 826 have named it.

## Audit

| What | Before |
| --- | --- |
| Wall | one 32 px tile of short strands, over masses thirty tiles wide |
| Read at 1x | brickwork, in a zone that is the inside of a living tree |
| Dark | a stair of squares, then black |

## Fix

- **One seamless drawing, 40 by 24 tiles** (`tools/art/heartgen.py`): roots grown into one another, each tapering to both ends, the great ones over the small, along one grain that parts round three burls.
- **It is a grown wall** (`StoneWall.GROWN`), so the dark falls by roots, a soffit's shade ends on no line, and hanging pieces are in one shade, as in the Boughs and the Evercrown.
- **A step under the edge tiles' wood**, so the line you walk on stays the brightest.

Changed by eye: the first drawing was level with the edge, and the walls outshone the floor. Its roots ended bluntly and read as slugs. Sap in the seams read as stray yellow blocks and was taken out. One root's side stood straight for three tiles and read as a break in the wall.

PixelLab: nothing spent.

Before and after: `shots/pass-836-heartwood-walls.png`.

## Tests

- New: `tests/test_root_wall.gd` (quieter and darker than the edge, no seam and no ruled line, roots of very uneven size), and `test_the_shipped_root_wall_is_fresh` in `tools/art/test_tilegen.py`.
- Changed: three tests used the Heartwood as their zone without a grown wall (`test_petal_wall.gd`, `test_stone_wall.gd`, `test_uneven_rock.gd`). They use the Haar now.
- Mutation checks: the zone not grown, the wood level with the edge, and roots of one size each fail a test. A weaker wander in the grain failed the check for ruled lines.

The result of the local suite is in the pull request.

## Bible

New 12.259; 12.250 points to it. `docs/art/zone-prompts.json` describes the roots.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The first zone's walls are grown, not tiled; the Haar still scatters tiles. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Haar's walls, one large drawing, the last zone that scatters tiles.
- The platforms' boards: a sagging, broken edge, and a cap where a support meets its board.
- Attacks lack staging: larger smears, one bold danger color on the ground.
- The Evercrown's ridge: two depth layers of petal and root forms.
- The shop: a painted portrait, and its empty panel filled or cut.
- The Everbloom avatar's base, for Sean's approval.
