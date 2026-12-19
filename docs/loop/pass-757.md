# Pass 757: the Drowned Warden is carved in planes, side on, with a rim

Date: 2026-12-19. No new notes from Sean. The queue's first item is still the pass 755 grade's
first defect: **"the guardians are flat, blocky two-or-three-tone shapes ... with no shading, rim
light or secondary detail and stiff symmetrical poses (the Drowned Warden, the Everbloom avatar,
Thane Vorrund ...)"**. The PixelLab guardian work waits on Sean's OK for the bases; the code-drawn
figures are the part that can go ahead. Pass 756 did the avatar. This pass does the Warden.

No PixelLab generations, credits or Autosprite credits were spent.

## Audit

`DrownedWarden._draw` drew a front-facing, mirror-symmetric figure: a box torso, a box head with
two eyes, a pauldron and an arm on each side, a crest spike. Its trouble was the opposite of the
avatar's. The stone was `b8b4a8`, luma 0.70, with a "light" of 0.86 used for one 4 px band and a
shade used for one 6 px band, so nine tenths of the figure was one pale tone, brighter than
anything the fill touches (`FoeLight.FILL_END` is 0.7). In the Wellspring it stood as a cream
cut-out. The style guide asks for a strict profile on anything that moves; the Warden wades,
stabs and slams, and faced the camera through all of it.

## The fix

- **Planes.** `STONE` drops to `8f9088` (0.56), under its own light (`c9c8b8`, 0.78). The back
  third of the torso and of the head is shade (`5c625f`, 0.37, inside the fill's band), and a new
  fourth tone, `STONE_FAR` (`434a4a`, 0.28), paints the far arm and the belt's far end. The top of
  the torso and its leading plane take the light.
- **A rim.** `RIM` (`d4fff6`), the spring's light, one pixel down the leading edge of the torso
  and the helm's brim and round the front of the near pauldron. It is paler than the lamp, so the
  eye and the chest lamp stay the accent.
- **Side on.** One lamp eye under a brow, a nose, a beard hanging forward off the chin. The far
  horn, far pauldron and far arm sit behind in shade; the far arm still rises for the wave and
  the slam, and shows over the shoulder. The near arm runs from the pauldron to the fist.
- **Secondary detail.** Two horns that curve toward its foe (the approved-pending base has a
  horned helm; the code-drawn one had a spike), carved seams, weed grown into the shaded flank,
  rivets on the bronze band, a bronze ring round the chest lamp, far strands of weed in shade
  behind the near ones, all trailing back.
- **A lean.** `lean()` moves the head 2 px into the wade, 3 px back as the trident draws back and
  4 px out behind the drive; the shoulders go half as far.

The fist, the trident, the aim line, the marks, the hitboxes and every number of the fight are
unchanged (`hand()` is tested where it was).

Looked at alone in seven states at 2x and 3x (the workbench's things capture; the lineup tool
cannot show the Warden, because it draws at `z_index` -1 behind the sheet's backdrop) and in the
Wellspring in its wade and its wave tell, before and after. It reads as a carved statue facing
its foe. It is still built from rectangles at a coarser grain than the hero; that waits on its
PixelLab base.

## Test

`test_drowned_warden_is_carved_in_planes_with_a_rim` (`tests/test_boss.gd`): the stone's luma is
0.4 to 0.65, the shade a mid tone a step under it, the far tone under the shade, the light a step
over, the rim brighter than the light, bluer than it is red and paler than the lamp; the head
leans forward in the wade, back in the thrust's tell and at least 5 px further out in the thrust,
and not at all in four other states; the fist is where the thrust is measured from. Mutation
checks: the old stone colour fails two checks; a wade with no lean fails one.

## Bible

Section 8.10 has a new paragraph, "How it is drawn", and names the test.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Two of the three guardians the grade named are done. Vorrund and the foes' mixed styles are untouched. |
| Bosses | 10 | 99 | The Warden's fight is unchanged; it faces what it fights. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- **The same treatment for Thane Vorrund**, the last of the three the grade named.
- The pass 755 grade's third defect: the tells look like debug overlays (the Warden's wave line,
  the avatar's lunge bar and dotted arc, Vorrund's leap). Check what the capture draws first.
- The lineup tool cannot show a foe that draws at a negative `z_index` (the Warden): put its
  backdrop on a layer under everything.
- The standing guardian item's fourth round starts with the Haar Wyrm (`-- --practice=1`).
- Still open: the 100 ms room budget (pass 746); the 13th palette ramp, waiting on Sean (pass
  740); painting the Everbloom's heart on the core's pattern (pass 753); a fall with the cloak
  blown up (pass 755).
