# Pass 685: the town's foot is fallen masonry, not stakes

Date: 2026-11-29. No new notes from Sean. From the queue, first item: pass 685 is the independent
grade, after one more item from the pass 680 grade (5.2/10). The hung-platform kit has had three
passes (670, 671, 676), so this pass takes the next concrete item on that list: "foreground stakes
along the bottom edge". The independent grade follows the merge. The PixelLab art loop stays gated
on Sean (three guardian bases wait for his OK); no PixelLab generations or Autosprite credits were
spent.

## Audit

The pass 680 room pictures read at 1x and 2x. The stakes are in the two stone cities:

- **`hearthroot/plaza`.** Along the frame's foot, a row of thin dark uprights over the cobbled
  ground, and two dark posts with boards leaning on them.
- **`spires/sky_steps`.** The same at the foot of the rain: stubs every 12 to 20 px and a post with
  boards at the left.

Both come from the near layer (12.11, 12.127). `FORE_KIND` drew Hearthroot and the Spires as
"fence": the low fringe was runs of timber stubs 3 to 4 px wide on a sagging rail, and each near
mass a broken post with two planks leaning on it. Measured: 29 and 21 columns of each zone's
foreground stand 8 px or more over the ground 5 px to both sides.

## What changed

Design bible 12.162 (new; 12.127 points to it); `tools/art/tilegen.py`,
`assets/bg/hearthroot_fore.png` and `assets/bg/spires_fore.png`.

- **`FORE_KIND` "masonry"** for Hearthroot and the Spires (the other zones are unchanged).
- **The fringe** (`_fore_masonry`): runs of two to four fallen dressed stones, each 10 to 18 px
  wide and never taller than it is wide, a seam of air between them, some with a broken corner.
- **The near mass** (`_mound_masonry`): a broken stretch of wall on the low rubble bank, four or
  five courses in running bond, tallest at one end and crumbling down in ragged steps to the other,
  a dark joint between stones and under each course, lit on the west face and along the top, no
  sliver of a stone at a course end, and a stone or two fallen askew at the low end.
- **`MOUND_STACKED`**: the matters held to `MOUND_OPEN_BLOCKS` (the Tower's heap and the wall).

Judged by eye at 1x in both rooms. A first try, a column drum on its side under a tumbled capital,
read as a cannon; the first wall lit each stone's top two pixels deep and stood lighter than a near
layer should, so the top is now lit one pixel deep by `_mound_contour` alone. Only the two changed
PNGs were written (by `tilegen.foreground`), not the whole of `tilegen.py`'s output.

## Tests

New `test_the_town_foot_is_fallen_masonry_not_stakes` (`tools/art/test_tilegen.py`): both zones are
masonry, no column of the foot stands 8 px or more over the ground 5 px to both sides (joints of one
or two pixels are bridged), and each mass shows at least 20 columns crossed by three or more lit
edges (laid courses). The other near-mass tests now read `MOUND_STACKED`.

Mutation check: with the old fence kind, 29 and 21 stake columns; the fence fringe alone, 28 and 16;
the timber pile alone, 0 coursed columns; the Tower's heap of blocks as the mass, 3 coursed columns.
Each fails. All 120 tilegen checks pass.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 41,428 checks passed, 0 failed, the timing budgets included.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The stone cities' near layer is their own stone. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

The independent grade of pass 685 follows this merge; its top unheld defect is next.
