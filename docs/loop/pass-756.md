# Pass 756: a rim and a mid tone on the Everbloom's avatar

Date: 2026-12-19. No new notes from Sean. The queue's first item is the pass 755 grade's first
defect: **"the guardians are flat, blocky two-or-three-tone shapes ... with no shading, rim light
or secondary detail and stiff symmetrical poses (... the avatar is a near-black blob on a dark
ground)."** The PixelLab guardian work waits on Sean's OK for the bases; the item names "a rim and
a mid-tone fill on the code-drawn guardians" as the part that can go ahead. This pass does the
avatar, the one the grader called a blob.

No PixelLab generations, credits or Autosprite credits were spent.

## Audit

`EvilAvatar._draw` drew a front-facing, mirror-symmetric figure out of rectangles: two equal
legs, a box torso, a box helm, a horn and a shoulder spike on each side. Its plate was `2a1e3a`,
luma 0.13, with a light of 0.24 and a shade of 0.07. The enemy style guide asks for body planes
between 0.2 and 0.4, because the room's light lifts only mid tones (`FoeLight.FILL_GAIN`): a
body painted near black takes no fill. In the fight picture (`avatar-lunge-tell`) the avatar was
a black shape with cyan corners against the throne hall's black-violet wall. The guide also asks
for a strict profile on anything that moves; the avatar faced the camera and slid without moving
its legs.

## The fix

- **Mid tones.** Plate `4a3c78` (luma 0.28), light `7a6cb0`, shade `281c44`, and a fourth tone,
  `34285a`, for the far leg. The line stays `0c0812` (0.04).
- **A rim.** `9be8ee`, the pale light of its own crystal, one pixel down the leading edge of the
  helm, the breastplate, the tasset and the near shin. It is paler than the crystal, so the
  crystal stays the accent.
- **Side on.** The far leg and far horn sit behind in shade; the near leg leads. The helm's visor
  juts toward its foe. One large crystal pauldron sweeps back over the near shoulder, with a dark
  facet, a mid facet and a lit facet. The first try put the spike under the helm, where it could
  not be seen; it moved back and draws over the helm's rear edge.
- **Secondary detail.** Plate seams, a gorget, a belt with a crystal buckle, a tasset over the
  near hip, knee cops, sabatons that point the way it faces, a lit fold down the cape, and a glow
  on the plate around the heart light.
- **A stride.** `stride()` scissors the legs 3 px either way while it walks.

The hitboxes, the blade's poses, the tells and every number of the fight are unchanged.

Looked at in the lineup tool at 2x (every state) and in the fight picture, before and after: the
figure now reads as an armoured knight in profile, and it stands off the hall's wall. It is still
built from rectangles at a coarser grain than the hero; that waits on its PixelLab base.

## Test

`test_everbloom_avatar_is_painted_in_mid_tones_with_a_rim` (`tests/test_boss.gd`): the plate's luma
is 0.2 to 0.4, the line under 0.06, the far leg between shade and plate, the light and the shade a
step either side, the rim 0.4 brighter and paler than the crystal; the legs stride at least 2 px
in a walk and stand still in four other states. Mutation checks: the old plate colour fails
three checks; a stride of zero fails one.

## Bible

Section 8.9 (the Avatar on the Throne) describes the new stance and tones and names the test.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | One guardian reads in its hall. The others (the Warden, Vorrund) and the foes' mixed styles are untouched. |
| Bosses | 10 | 99 | The avatar's fight is unchanged; it can be seen now. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- **The same treatment for the other two the grade named**: the Drowned Warden, then Thane
  Vorrund (mid tones, a rim, a far side in shade).
- The pass 755 grade's third defect: the tells look like debug overlays (the Warden's wave, the
  avatar's lunge bar and dotted arc, Vorrund's leap). Check what the capture draws first.
- The standing guardian item's fourth round starts with the Haar Wyrm (`-- --practice=1`).
- Still open: the 100 ms room budget (pass 746); the 13th palette ramp, waiting on Sean (pass
  740); painting the Everbloom's heart on the core's pattern (pass 753); a fall with the cloak
  blown up (pass 755).
