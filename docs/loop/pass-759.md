# Pass 759: a guardian's mark is light with a falloff, not a box

Date: 2026-12-19. No new notes from Sean. The queue's next item is the pass 755 grade's third
defect: **"the tells look like debug overlays - hard cyan or pink rectangles, ledge outlines and
dotted square arcs laid over the art (the Warden's wave, the avatar's lunge, Vorrund's leap)"**.
The item says to check first whether the capture draws guides a player never sees.

No PixelLab generations, credits or Autosprite credits were spent.

## Audit

The capture adds nothing. `workbench/capture/shot.gd` draws no guides, and the three frames the
grade saw are what a player sees. Six guardians mark the ground a blow will take, each in its own
`_draw_marks`, all on one pattern grown over passes 729 to 749:

- a 3 px bar of flat colour inside a 4 px black box, one pixel wider than the bar;
- at each end a 2 by 8 px post in a 4 by 9 px black box;
- beads from the guardian to the posts, each a 3 px square on a 5 px black square, along a
  straight line through the air;
- for the Warden, a 3 px cyan line in a 5 px black bed along every tread and up the face of every
  stone the wave climbs, which is the "ledge outline" the grade names.

The black boxes were added so rain, dust and lit water would not swallow the marks. They are also
what makes a mark read as an overlay: nothing in the room has a hard black box round it.

## The fix

`TellMark` (`scripts/bosses/tell_mark.gd`) draws every part, and the six guardians call it:

- **The ground** (`ground`): a hot line of the guardian's own light, 2 px deep and exactly as wide
  as what lands, its middle lifted toward white. Under it a 1 px dark seam, in place of the box.
  Over it a glow of seven rows (alpha 0.62 down to 0.04), each row 2 px shorter at each end than
  the one under it.
- **The flare** (`flare`): where a post stood. Three pixels wide and bright at its foot, one pixel
  and faint at its tip, 12 px tall, with no bed. The Warden's risers are flares as tall as the
  climb, so the light thins as it goes up the stone. Each spike of Vorrund's burst is a 6 px point.
- **The motes** (`motes`): where beads ran. One pixel where they leave the guardian, a small cross
  of light where they arrive, on a dark cross one pixel wider and never a square. They follow the
  blow: an arc over Vorrund's leap (`MARK_ARC` 22) and the Likeness's swing (8), a skim along the
  floor for the avatar's drive (it ran through the air from the blade before), a straight fall from
  Skyrend's wingtips. Gloamweaver's dew drops down her silk were never boxed and are unchanged.

No mark's place, width or timing changed: `leap_mark`, `lunge_mark`, `heavy_mark`, `stoop_mark`,
`landing_marks`, `wave_run` and `burst_line` are untouched, and so is every hitbox.

Looked at in seven fight frames at 1x and at 3x (Vorrund's leap and burst, the Warden's wave, the
avatar's lunge, the Likeness's heavy, Skyrend's stoop, Gloamweaver's drop). Each mark reads as
light lying on the ground. The first try's glow (five rows from 0.5) could hardly be seen at 1x, so
it was raised to seven rows from 0.62. The line is thinner than the old bar (2 px, 3 before); over
the Warden's lit pool it still shows at 1x, because the seam sits under it.

## Test

`test_a_guardians_mark_is_light_with_a_falloff_not_a_box` (`tests/test_boss.gd`, 58 checks): the
hot line is exactly the mark's width and at most 2 px deep; each glow row is fainter and shorter
than the one under it and inside the line's ends, at least five rows, the last under 0.1; nothing
black is deeper than the seam; the line shows from the tell's first frame; a flare narrows from 3 px
to 1, fades from foot to tip and has no bed; a mote leaves as one pixel, is drawn in strokes one
pixel thick, and grows as it arrives; an arc meets the line at both ends; all six scripts draw
their mark through `TellMark` and none keeps a black bed; the bible names the test. Mutation
checks: a glow of one flat alpha fails two checks; a black box put back under Skyrend's mark fails
one.

## Bible

Section 8 has a new paragraph, "A mark is light, not a box (pass 759)", before the guardians'
numbers. `docs/art/guardian-briefs.json`: the tells of Gloamweaver's drop, Skyrend's stoop,
Vorrund's leap and burst, the Likeness's heavy and the avatar's lunge say line, flare and sparks.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Six marks read as part of the fight; their place and timing are unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The boxed marks are gone from six guardians; seven marks elsewhere are still boxed. |
| Bosses | 10 | 99 | Unchanged fights; the marks follow the blows they announce. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The marks still drawn as boxes, to move onto `TellMark`: the core's beam (`core_beam.gd`), the
  heart's burst (`everbloom_heart.gd`), Durgan's stomp (`durgan.gd`), the Foreman's pound
  (`foreman.gd`), falling rocks (`rubble.gd`) and Gnarlmaw's plunge (`gnarlmaw.gd`). Then the
  crystal spikes' marks and the Wyrm's geyser, which draw their own.
- The pass 755 grade's further defects (the queue's next item): dead black framing first.
- The lineup tool cannot show a foe that draws at a negative `z_index` (the Warden).
- The standing guardian item's fourth round starts with the Haar Wyrm (`-- --practice=1`).
- This is the fourth pass since the pass 755 grade: the next pass takes the independent grade.
- Still open: the 100 ms room budget (pass 746); the 13th palette ramp, waiting on Sean (pass
  740); painting the Everbloom's heart on the core's pattern (pass 753); a fall with the cloak
  blown up (pass 755).
