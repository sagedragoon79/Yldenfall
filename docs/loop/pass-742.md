# Pass 742: the mark that lay under the floor

Date: 2026-12-17. No new notes from Sean (the four in `workbench/notes.json` are all answered or
waiting on him). His standing item of 2026-12-10 is still the queue's first and this pass takes
its next turn: **Gnarlmaw**, for the third round (`-- --practice=2`). Guardian art is blocked at
the limit of three bases waiting on his OK, so this is mechanics and readability. No PixelLab
generations or Autosprite credits were spent.

## Audit

This round's ask, set by pass 741: **is there a place in the arena where the answer the fight is
built on has no room to be played, and does anything there answer it instead.**

Gnarlmaw's phase 2 answers to the plunge by reading its mark and leaving it. The Root Chamber is
three storeys: the chamber floor, a low ledge five rows over it on each wall, and a high ledge
five rows over that. The plunge aims at the hero wherever he stands, and the head falls the whole
way from the ceiling to the floor, so it passes **through** both ledges on the way down. Probed
from each storey, it struck everywhere:

| The hero stands on | Struck | Where the mark was drawn | Under his feet by |
| --- | --- | --- | --- |
| The chamber floor (y 320) | yes | y 320 | 0 px |
| The low ledge (y 224) | yes | y 320 | 96 px |
| The high ledge (y 144) | yes | y 320 | 176 px |

So the answer had room — from every one of the twenty ledge columns a run along the ledge leaves
the plunge, and at a ledge's wall end running the other way off it does too — but on a ledge
**nothing said where the plunge was coming down**. The only mark lay on ground the hero was not
standing on, as far below him as a storey or two. This is the rule every guardian has been held
to since pass 727 (the Foreman): a mark is drawn where the hero stands, not only on the floor.

The second finding is pass 726's own open note, closed here. The dangle's sacs hang `DANGLE_TIP`
(160 px) over the chamber floor, which is 16 px **below** the top of the high ledges, and the drop
was clamped only to 70 px inside the walls. Dropped over a high ledge — and the clamp allows 26 px
of each — the whole opening the dangle exists for hung inside stone. The tail also swings like a
pendulum, up to 15 px each way at the tip, so clearing the ledge by its radius alone was not
enough.

## What changed

Design bible 8.1; `scripts/bosses/gnarlmaw.gd`, `docs/art/guardian-briefs.json`,
`workbench/capture/capture_all.py`, `tests/test_gnarlmaw_arena.gd`.

- **`Gnarlmaw.plunge_marks`** returns one mark per surface the plunge's column drives through,
  top-down with the chamber floor last, each at the head's full width (`PLUNGE_MARK_HALF` 24) from
  the tell's first frame. `_surfaces_under` reads them off the room, so it is the room's own ledges
  that are marked and not this layout written into the script. The tell draws a shadow, a bright
  line and a post at each end on every one of them; the beads of dust still fall down the two
  edges from ceiling to floor, since that is the whole of what the head passes through.
  `plunge_mark` is unchanged and still names the chamber's floor.
- **`Gnarlmaw._dangle_x`** nudges the drop toward the middle of the room in whole tiles until
  nothing stands in the column the tail swings through, measured out to **`dangle_reach`**: the
  sacs' drawn width (`TAIL_RADIUS` x the fullest of `TAIL_SCALES`) plus the whole of the pendulum's
  swing at the tip (`DANGLE_SWAY`, lifted out of `_place_segments` as a constant). Over the west
  high ledge the drop moves from x 86 to 136; over the east one from 554 to 506. The tail is never
  clamped outside the room.
- The workbench's `gnarlmaw-plunge-tell` frame now stands the hero on the **west low ledge**
  instead of the floor, where all three surfaces are marked at once: the ledge above him, the one
  under his feet and the floor below.

## Tests

- `test_the_plunge_is_marked_on_every_surface_it_drives_through`: from four ledge spots and one on
  the floor, the marks are counted, each is at the head's full width and centred on the column on
  the tell's first frame, one of them lies on the surface under the hero's feet, the last is the
  chamber's floor, none moves or grows before he lands, and a hero on the marked ground is struck
  there. Then from every column of both ledges a run along it leaves the plunge.
  Mutated (`plunge_marks` back to the floor alone): fails on the count and on the mark under his
  feet, from all four ledge spots.
- `test_the_dangling_tail_hangs_clear_of_the_ledges`: with the hero at twelve places on the floor
  and both ledges on both walls, no ground stands in the column the tail swings through, and no
  sac passes into a ledge through a whole swing of the pendulum (130 frames).
  Mutated (the old clamp): fails at eight of the twelve, the drop sitting at x 86 or 554 with the
  sacs in the ledge tiles.
- The fight's existing tests are unchanged and still pass, `test_the_plunge_is_marked_at_its_width_and_left_by_a_run`
  and `test_the_dangling_tail_is_cut_from_the_floor` included: the floor mark and the dangle over
  open ground are what they were.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. The arena's three storeys are what made the single floor mark wrong; none of them moved. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer and three guardian bases wait on his OK. |
| Bosses | 10 | 99 | A hero on either ledge was struck by a plunge whose only mark lay a storey below him, and the dangle's opening could hang inside the stone it was meant to be cut from. Both are read where the hero is now. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. The ledge marks ride the plunge's own tell sound. |
| Stability and performance | 5 | 99 | Unchanged - at most three short rects per plunge tell, on one guardian. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.8.

## Next

**Waiting on Sean**, unchanged from pass 740: whether the master palette grows a 13th ramp of
cool neutrals (96 -> 104), so the far and ridge backdrop layers can be posterized as the grade
asks. `shots/haar-far-posterized.png` is the evidence, and until it is answered the grade's
second defect cannot be closed.

The standing guardian item's third round continues: **the Foreman** (`-- --practice=3`) is next.
Durgan's and Gnarlmaw's rounds both ran before his in the second round's order, and this round has
now taken the Haar Wyrm (741) and Gnarlmaw (742); the Foreman's open notes from pass 727 are that
the pound's reach is not marked on the floor, his sprite stands 67 px over a 46 px body, a second
rock can hang 40 px from the hero's, and the thrown boulder has no landing mark. The ask this
round stands as pass 741 set it, and this pass adds one to it: **where a guardian strikes through
ground the hero is standing on, is the ground he is standing on the ground that is marked.**

Otherwise the pass 738 grade's list in its order: pixel density (Skyrend and Snapcrown drawn at
two to three times the hero's feature size, and the fight frames saved at 800 x 480 beside
1920 x 1080 room pictures); the hero's silhouette; the three-band value policy; the corridor
layouts; the tilesets' corners; the shared outline and face rule; the lighting's direction; the
hue monotony; the shop's icons; and the foreground occlusion layer. One small mechanical item is
still open from pass 733: `fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png`
frame both actors in the bottom fifth of a crop clamped to a tall room's top.
