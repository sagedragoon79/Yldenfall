# Pass 822: the Sky Steps hang round one great ruin

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grades of passes 819 to 821 name rooms
assembled from tiles, and the last one names the Sky Steps the worst.

## Audit

| What | Before |
| --- | --- |
| Frame | 40 tiles wide in a view of 60: brick filled a third of the picture |
| Footings | eight decks, five or six tiles wide, one slab |
| Landmark | none |
| Tapering islands (found on the way) | the keel hung a row under each haunch, as loose purple slabs |

## Fix

- **The room fills the view** (60x45), with `screens: 1, 2` where it was.
- **A broken belfry on its own island** is the landmark, and the climb goes over it. Two lesser stone islands and a broken stair vary the footings.
- **What was played is kept**: the purse and the decks round it are cell for cell the same; the last leap, its veil and the exit moved 20 columns
  east together. No pickup changed its id.
- **`StoneKeel` starts on a haunch's slope**, and is outlined only where air is beside it.

Changed by eye: the first draft had the launch island one row too high, which the leap's test caught. The keel's loose slabs showed in the first
picture. No generations spent.

Before and after: `shots/pass-822-sky-steps.png`.

## Tests

- New: `test_the_sky_steps_hang_round_one_great_ruin`, `test_keel_a_tapering_island_hangs_on_one_rock`.
- Changed: the two tests of the last leap start 20 columns east. The keel's "stays in open air" test counts a haunch's open half as air.
  The bank test leaves out the roof's haunches, which the Sky Steps had none of before. The bible counts 28 rooms 60 tiles wide.
- Mutation checks: a keel that ignores the slope, the old outline, and the old room each fail a test.

The result of the full local suite is in the pull request.

## Bible

New 12.241; 3.3 and the Stride's gate point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Sky Steps have a landmark and footings of several sizes; Sunlit Bough and the Threshold are next. |
| Art cohesion | 15 | 98 | No brick fill in the frame; islands that taper are one rock. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Sunlit Bough (`boughs/sunlit_bough`) the same way: one landmark, slopes, footings of several sizes. Then the Threshold's even pillars.
- The Spire Stair is still a 40-tile shaft of alike decks.
- The Gloamweaver's drop tell: lower in the frame, a rim, paler fog behind her.
- The Everbloom avatar's base, for Sean's approval.
