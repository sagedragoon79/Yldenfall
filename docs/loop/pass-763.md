# Pass 763: a great leaf is whole world pixels

**Why this pass.** No new note from Sean. The queue's first item (the pass 755 grade's
guardians) waits on his OK of the PixelLab bases. The second item is the pass 760 grade's first
defect, "smooth vector-like vines (the sunlit bough) ... behind crisp tiles". Pass 761 put the
limbs, the tendrils and the shelves' arms on the pixel grid and left one thing: the boughs'
great leaves.

## Audit

Looked at `assets/bg/boughs_mid.png` and `boughs_far.png` at 1x, and at `boughs/sunlit_bough`.
`leaf_shape` (`tools/art/tilegen.py`) stamped a leaf one texel at a time along a turned axis:

- the edge was a smooth oval, finer than the stepped limb it hangs from (12.186);
- turning the stamp left a texel-fine dither of holes across the blade, so a leaf showed the
  sky through a screen-door pattern;
- the midrib was a hairline one texel wide, and the leaf had no other drawing in it.

Fifty-odd leaves across the two layers; the cluster behind the hung shelf in the sunlit bough
is the largest smooth shape in the frame.

## Fix

- `leaf_cells` gives a leaf as world pixels: a lens (two parabolas meeting in a point at each
  end) in place of the round-ended oval; a world pixel is in the blade when its centre is, so
  the blade is closed. The rim, the midrib and raked side veins (one every 6 world pixels, on
  blades at least 12 wide) take the vein tone.
- `leaf_shape` paints the cells with `put_block`. Tones, counts, places and sizes are unchanged.
- `boughs_far.png` and `boughs_mid.png` were regenerated; no other layer calls `leaf_shape`.

Looked at both layers beside the ones from before and at `boughs/sunlit_bough` at 1x: the
leaves read as drawn leaves with stepped edges and veins. What I saw and left: where two leaves
of one tone overlap, their veins cross and the cluster is busy at its heart; the far layer's
small leaves are a rim and a midrib, which is right for the haze. The fog bands are untouched.

## Test

- `tools/art/test_tilegen.py` (128 checks, three new): a great leaf is whole world pixels in
  two tones; `leaf_cells` is a closed blade (no holes in any row) with a rim, a midrib and side
  veins, and a narrow leaf has a midrib only; the shipped bough layers match the generator.
- Mutation check: `leaf_shape` painting with `put` at render coordinates again fails "a great
  leaf: the world pixel ... is split"; dropping the side veins fails the blade-share check ("926 of 1121 cells are blade").
- The Python art tests are not in CI or `tools/run_tests.sh`; they were run by hand.

## Bible

New section 12.188, "A great leaf is whole world pixels".

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The boughs' backdrop is all on the grid now; the guardians' texel size is open and waits on Sean. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more single screens at 60x34, one or two a pass, the ones the grades named first:
  `spires/storm_ledge`, the amber falls, the source hall; then the rest of Hearthroot.
- The pass 760 grade's fifth defect: the core's beam, a tell on the guardian itself, a larger
  hit in the Kettleforge.
- Still open: the crystal spikes' marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms
  room budget (pass 746); the 13th palette ramp, waiting on Sean (pass 740).
- An independent grade is due at pass 765 (the last was pass 760).
