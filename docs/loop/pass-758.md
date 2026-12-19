# Pass 758: Thane Vorrund stands side on, in planes, with a rim

Date: 2026-12-19. No new notes from Sean. The queue's first item is still the pass 755 grade's
first defect: **"the guardians are flat, blocky two-or-three-tone shapes ... with no shading, rim
light or secondary detail and stiff symmetrical poses (the Drowned Warden, the Everbloom avatar,
Thane Vorrund ...)"**. The PixelLab guardian work waits on Sean's OK for the bases; the code-drawn
figures are the part that can go ahead. Pass 756 did the avatar and pass 757 the Warden. This pass
does Thane Vorrund, the last of the three.

No PixelLab generations, credits or Autosprite credits were spent.

## Audit

`ThaneVorrund._draw` drew the king square to the camera: a box robe of one dark teal (`2e4f5a`,
luma 0.28) with a 3 px band of light across its top, a box head with two eyes, and a beard that
was a flat pale block down his middle (`b8b8c0`, luma 0.72, past `FoeLight.FILL_END`, so the
brightest and flattest thing on him). Two black blocks stood for boots, the axe hung beside him
with no arm to it, and its head was a square. The stillglass on his back was four rectangles with
one light column each. The style guide asks for a strict profile on anything that moves; he walks,
chops, sweeps and leaps.

## The fix

- **Planes.** The robe is four tones: `ROBE` (`40727e`, 0.39) toward us, `ROBE_LIGHT` (0.53) down
  his front, `ROBE_DARK` (0.27, inside the fill's band) down the back third and in two folds below
  the belt, and `ROBE_FAR` (0.21) for the far arm. The mantle and the crown have a dark back and a
  light front; the beard is three tones with its body at 0.61.
- **A rim.** `RIM` (`d2f6f2`), the hall's cold light, one pixel down the leading edge of the robe,
  the mantle, the brow and the crown. It is nearly white, so the stillglass stays his accent. The
  glass throws its own magenta on his back edge.
- **Side on.** A brow, one eye, a nose; the beard hangs forward off the chin to the belt, with a
  gold ring at its tip, and the tip trails the head. The back of his head is stillglass. The far
  boot sits behind the near one and they step as he walks.
- **Arms.** The near arm runs from the shoulder to the hand on the haft in every state; the far arm
  reaches the haft behind it, in shade. Thrown down, the arm lies along him and the axe is where it
  fell.
- **Secondary detail.** Five pointed spars of stillglass (four before), each with a lit face and a
  face in shade; gold points on the crown's front and glass up its back; a belt; a rotted hem; boots
  with a lit top; an axe head that flares to a bright edge, its back half glass, a gold band on the
  haft.
- **A lean.** `body_lean()` is the old lean of the shoulders into each blow. `head_lean()` is new:
  the head goes 1 forward in the walk, 2 back as the axe goes up or is drawn back, 2 further out
  than the shoulders in the blow, and back when a parry throws him.
- **The raised axe clears the crown.** In the chop's tell and the leap's, the axe head sat on top of
  the crown and face. It is held higher now, so the edge that glints is seen over the crown.

`axe_rect`, the marks, the hitboxes and every number of the fight are unchanged.

Looked at alone in eleven states at 2x and 4x (the workbench's things capture) and in the Hall of
Still Water in the chop's tell. He reads as a king in profile with glass down his back. He is still
built from rectangles at a coarser grain than the hero; that waits on his PixelLab base.

## Test

`test_thane_vorrund_stands_side_on_in_planes_with_a_rim` (`tests/test_boss.gd`): the robe's luma is
0.3 to 0.5, the shade a step under it and inside the fill's band, the far tone under the shade, the
light a step over, the rim far brighter, cold and paler than the stillglass; the beard is three
tones with its body under `FILL_END`; he leans into the walk, back in each tell and at least 6
further out in each blow, back when reeling, and not at all in six other states; the chop's and the
sweep's boxes are where they were; the bible names the test. Mutation checks: the old robe colour
fails two checks; a walk with no lean fails one.

## Bible

Section 8.7 has a new paragraph, "How he is drawn". `docs/art/guardian-briefs.json` describes the
profile, the rim and the pointed spars.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | All three guardians the grade named are done in code. The foes' mixed styles are untouched. |
| Bosses | 10 | 99 | Vorrund's fight is unchanged; he faces what he fights, and the raised axe reads over his crown. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The pass 755 grade's third defect: the tells look like debug overlays (the Warden's wave line,
  the avatar's lunge bar and dotted arc, Vorrund's leap bar and beads). Check what the capture
  draws first.
- The lineup tool cannot show a foe that draws at a negative `z_index` (the Warden): put its
  backdrop on a layer under everything.
- The standing guardian item's fourth round starts with the Haar Wyrm (`-- --practice=1`).
- Still open: the 100 ms room budget (pass 746); the 13th palette ramp, waiting on Sean (pass
  740); painting the Everbloom's heart on the core's pattern (pass 753); a fall with the cloak
  blown up (pass 755).
