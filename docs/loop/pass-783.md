# Pass 783: the Marsh Hag Matriarch's base, and decks that hang in what their zone grows

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) waits on PR 870. The Matriarch is the next guardian in the art order, and nothing can be animated
until Sean has seen her base. That took 12 generations, so the pass also took the repeated platforms the pass 780
grade names.

## The Matriarch's base

- Two PixelLab views at 208 px, both kept on the first take: side on, in her daughter's style, and three-quarter,
  anchored on the side view. 12 generations, no credits.
- `tools/art/hag_base.py` cleans the grey flecks off the reeds' edge and puts both views on 48 of their own colors. On the
  master palette, which has no olive, her moss broke into green and orange speckle.
- For approval: `shots/hag-matriarch-base-for-approval.png`. No animation, turns included, until Sean says yes.
- To settle with the animation: she stands 75 px in the world, 81 with her staff. Her hitbox is 26 by 44, cut for the
  drawing she has now, so it will have to grow, and that changes the fight.

## Audit: the platforms

Twelve rooms side by side. The trestles differ by zone. The hung decks did not: the Heartwood, the Boughs and the
Haar hung every one from the same triangle of two ropes and a pulley block.

## Fix

- The Heartwood's decks hang in living roots, the Boughs' in leafy vines, and the Haar's from timber drop posts, some
  snapped and spliced with rope (`HungStrand`).
- One end of every deck is stouter than the other.
- Before (left) and after: `shots/pass-783-holds.png`.
- Two things were redone after a look: the roots were brighter than the decks, and the vines' first leaves read as thorns.

## Test

- `test_plank_the_woods_and_the_haar_hang_their_decks_their_own_way`. It failed first on a true miss: the Haar's sound
  posts were a matched pair.
- Mutation checks: with the Boughs back on the block, a gap in the root, both posts free to snap, and the fade taken
  out, the matching check failed each time.

## Bible

New 12.205; 12.148 points to it. The enemy style guide has the Matriarch's palette beside the Warden's.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Three zones hold their decks in their own material; the backdrops still read as flat shapes. |
| Bosses | 10 | 99 | Unchanged; the Matriarch's base waits on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Bark Knight Captain's base, for Sean's approval.
- A pale strip under every hung raft, between its logs and the shade below (seen at 2x in the sunlit bough).
- The Drowned Warden's colors in the room, once PR 870 is merged.
