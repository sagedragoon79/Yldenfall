# Pass 780: the 13th palette ramp, and the backdrops drawn on it

**Why this pass.** The first item of the queue is Sean's (2026-12-21): the 13th ramp is approved.
Add it, then posterize the far and ridge layers as the pass 738 grade asked, and check the Haar's
slate sky, its mist bank and the Evercrown's wine haze in screenshots. No new notes from Sean.

## Audit

- The far and ridge layers shipped 67 to 429 colors each (the Boughs' far layer is clean, at 4).
  The Haar's mid layer had 23.
- The ramp alone does not fix it. With slate in the palette, the nearest of all 104 colors still
  sent the Haar's fog to olive and the stone ridges to violet.

## Fix

- **Slate**, a ramp of eight cool neutrals, last in the palette (96 to 104). `master.gpl`, `.json`,
  `.hex` and `.png` are rebuilt, and the art prompts say 104.
- **`posterize`** puts each far and ridge layer, and the Haar's mid layer, on the ramps it is
  painted in. Flat fields are solid; the seam between two steps is a checker; thin lines stay whole.
- **The Haar's sky** is painted in slate instead of a violet night under a green blend.
- **Hearthroot's houses and the Spires' towers and hill** each take a stone of their own from the neutral
  ramps. The full suite caught both skylines coming out one color (12.94, 12.98); no test was loosened.

Five versions were looked at in the game. A full ordered dither, and one in quarters, both read as a
screen door at full size, and were dropped.

Looked at in twelve rooms, at 1x and at full size, before and after (`shots/pass-780-backdrops.png`):
the Haar's slate sky and fog hold their hue and its far limbs show better; the Evercrown keeps its wine.

Seen and left:
- The crystal halls' ridges show fewer facets than they did: their ramp has one step to spare.
- A few checker patches on the Tower's crags and the Heartwood's roots stand alone.
- The skies of the Spires, Vorrhallow and the Evercrown keep their noise grain (12.6), which is
  finer than the new planes in front of it.

## Test

- `test_every_backdrop_layer_is_on_the_master_palette` replaces the test that measured the fault.
- `test_the_master_palette_has_muted_ramps_and_a_pixellab_copy` asks for 13 ramps, slate last and nearly grey.
- Five guards in `tools/art/test_tilegen.py`: the flat field, the seam, the thin line, the lights, and
  slate in no other sky.
- Mutation checks: each of the flat-field rule, the thin-line rule, the checker, the lights' second step,
  "a palette color stays" and "no other sky takes slate" was taken out in turn, and its guard failed.

## Bible

12.203 is new; 12.2 has the ramp; 12.184 points to it. The enemy style guide says 104.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Every backdrop layer is on the palette. Snapcrown, Skyrend, the avatar and the mini-bosses are still coarser than the hero. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The guardians' frozen deaths (bark_captain, clockwork_alpha, durgan, foreman, hag_matriarch, likeness).
- The catalogue's wrong pictures.
- The Drowned Warden's colors in the room.
- The Marsh Hag Matriarch's base, for Sean's approval.
