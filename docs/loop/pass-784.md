# Pass 784: the Bark Knight Captain's base, and a raft's shade that starts at its logs

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) still waits on PR 870. The Captain is the next guardian in the art order, and the Matriarch's is the
only other base waiting. The pale strip under the hung rafts was seen in pass 783.

## The Captain's base

- Two PixelLab views at 208 px, both kept on the first take: side on, in his own knights' style, and three-quarter,
  anchored on the side view. 12 generations, no credits.
- `tools/art/bark_base.py` finishes them through the Matriarch's steps (`hag_base.py` now takes any guardian): a grey
  halo cut from outside his outline, his far foot and his lance brought down to his near foot's line, and one palette
  of 40 of his own colors.
- For approval: `shots/bark-captain-base-for-approval.png`. No animation, turns included, until Sean says yes.
- To settle with the animation: he stands about 76 px in the world, his lance 90. His hitbox is 28 by 52, so it will
  have to grow. The fight measures his lance (`LANCE_FROM` to `LANCE_TO`, 96 px, at `LANCE_Y` -26), so it is a sprite
  of its own, cut off the base and turned in code (style guide 1f), and `LANCE_Y` may move with his fist.
- He is dark: his median luma is 0.22 against the cast's 0.43. That suits the Boughs' pale air (0.41), and is to be
  checked in the Thorn Yard.

## Fix: the strip under the rafts

- `AirShade` counted a hung deck as a whole solid cell. A raft's logs stop 13 px down their 16, so bare backdrop
  showed between the logs and their shadow. A raft is now a kind of its own that casts from its logs.
- It touches the Heartwood, the High Boughs, the Haar and the Sunken Spring.
- Before (left) and after: `shots/pass-784-rafts.png`.

## Test

- `test_air_a_raft_casts_from_its_logs`. Its first version was too loose: two of three mutations passed it. Pinned to
  the shade's value 10 px down, it then found a bug in the fix (the raft's kind was read as a haunch).
- Mutation checks: with the raft counted as a whole cell, its own cell shaded from the board, its logs as deep as the
  cell, and its kind read as a haunch, the check failed each time.

## Bible

New 12.206. The enemy style guide has the Captain's palette beside the Matriarch's.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The rafts sit on their own shadow; the backdrops still read as flat shapes. |
| Bosses | 10 | 99 | Unchanged; the Matriarch's and the Captain's bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The independent grade is due (pass 785).
- The Clockwork Alpha's base, for Sean's approval. It is the third waiting, so no more after it until Sean answers.
- The Drowned Warden's colors in the room, once PR 870 is merged.
