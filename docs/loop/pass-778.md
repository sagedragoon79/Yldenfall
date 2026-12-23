# Pass 778 (art pass 12): the Drowned Warden's base, polished at guardian scale

**Why this pass.** The first item of the queue is Sean's (2026-12-21): the Drowned Warden's base
(art pass 11) is approved, and needs polish before it is animated: shading and rim light to the
hero's pixel density, a cleaner silhouette, and the cyan lamp, eyes and trident reading crisply.
This pass is the polish. The clips and the fight come next, after his look at it.

## Audit

The approved base is a 112 px canvas: 104 px from sole to trident tip and 96 to the horns,
so 52 and 48 world px at 2x. The Warden's hit box is 104 world px tall. Drawn at its fight's size, each
of the base's pixels would have been more than two of the hero's.

## Fix

- **Redrawn at the size it fights at.** The base was scaled up without smoothing to fill the
  256 px canvas, then redrawn there by PixelLab at one pixel's grain: 113 world px from its soles
  to its horns. The design is the approved one: cracked limestone, verdigris plate edged in
  bronze, bone horns, cyan eyes and lamp, the trident.
- **Both feet on one ground line** (bible 12.3). The generator lifted the far foot 4 px side on
  and 9 px in three-quarter view. The far shin is lengthened to stand on the near foot's line.
- **Teal flecks** on the stone's edge and down the trident take the color beside them.
- **One palette of 48 for both views.** Tried on the master palette, the verdigris went
  grey-olive and the cyan pale: it has no blue-green ramp. The style guide lists it as an exception.
- `tools/art/warden_polish.py` does the last three steps from the raw redraws.

Looked at 1x, 2x and 4x, and in the Wellspring at real size beside the hero and the code-drawn
Warden (`shots/drowned-warden-polished-base.png`, a mock-up).

Seen and left: in that mock-up it stands shorter than the code-drawn Warden, whose horns reach
about 134 px, 30 over its own hit box. The hit box is right for the new one. A taller Warden would
have to be built of parts (style guide 2).

## Cost

Four `edit_image_pro_flash` calls, 9 generations each: 36 of the subscription's 4,045, no credits.
Two were kept.

## Test

- `test_the_wardens_polished_base_stands_on_one_ground_line` (`tests/test_warden_arena.gd`, 12
  checks): the canvas, both feet on one line, no half-clear pixels, its height against the hit box, the cyan, the
  shared palette, the bible.
- Mutation check: with the raw three-quarter redraw in place of the finished one, the ground line
  and the palette checks fail.

## Bible

8.10 records the base and names the test. The enemy style guide has the palette exception and a new
step 1e, how to polish an approved base.

## Rubric

Nothing in the game is drawn differently yet, so no category moves.

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged: the base is not in the game yet. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Animate the Warden from this base and put it in its fight, in the manner of Thane Vorrund
  (pull request 870, which holds the importer's guardian entries; merge that first if Sean has
  approved it). About 25 generations. States: wade, thrust, wave, dive, geyser, exposed, undertow, slam,
  recover, staggered, roar, dying. The thrust follows the hero at any angle, so cut the trident
  out as a part that turns at the fist.
- Then Sean's 13th palette ramp, the guardians' frozen deaths, and the catalogue's wrong pictures.
- The independent grade: nothing in the game looks different after this pass, so it waits for pass 780.
