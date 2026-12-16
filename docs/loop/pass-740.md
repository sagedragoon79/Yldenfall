# Pass 740: the backdrop's one gradient, and what the 96 cannot hold

Date: 2026-12-16. No new notes from Sean. His standing item (2026-12-10) went round all thirteen
guardians a second time in pass 737 and what each one left open is art; pass 738 was the
independent grade and pass 739 took its third defect. This pass takes the grade's **second**
defect, the one named by three gradings running: "the backdrops are smooth gradients and blurs,
not pixel art (posterize every parallax layer to the 96-colour master palette and dither the band
transitions)". No PixelLab generations or Autosprite credits were spent: three guardian bases
already wait on Sean's OK (the limit of three), and nothing here touches a sprite.

## Audit

Two findings, both measured.

**1. The grade is right about the art, and the numbers are bigger than they look.** Every shipped
parallax layer, counted off `art/palette/master.json`:

| Layers | Colours | Off the master palette |
| --- | --- | --- |
| `mid` (11), `fore` (11), `hang` (11), `boughs_far`, `gym_far` | 3 to 27 | 0, except `haar_mid` 17 and two `fore` 2 each |
| `far` (9 of 11) | 119 to 323 | 112 to 313 |
| `ridge` (10) | 69 to 646 | 64 to 640 |

The painters blend: a mote's glow (`far_motes`, `glow_dot`), a ridge's soft edge, an alpha
composite. A blend of two master colours is not a master colour, and nothing afterwards put them
back. `heartwood_ridge` ships 640 off-palette colours out of 646.

**2. The prescription cannot be followed as written, and that is the finding.** Snapping those
layers back onto the 96 was tried three ways — nearest in RGB, nearest in Oklab, and nearest
restricted to the pixel's own ramp — and every one swung the zones' hues, because the master
palette (12.2) is 12 ramps that are each either saturated or warm-muted and holds **no
desaturated cool neutrals**. The Haar's slate sky goes violet and its mist bank olive; the
Heartwood ridge's soft brown falloff, whose gradient lives in its *alpha*, comes out as a two-tone
checkerboard. `shots/haar-far-posterized.png` (on the workbench's Shots tab) holds three layers
side by side, as they ship and as the snap makes them. Hearthroot's far layer, the one that was
nearly clean already, is the only one the snap leaves alone.

Two more measurements point the same way. The zone hazes (12.5) and the day air (12.112) are
off-palette by design, and snapping *them* collapses the Evercrown's wine onto plain `night-1` —
the one violet 12.48 was written to get away from — and the Boughs' pale green air onto a warm
ash. So the runtime haze cannot be made palette-closed either.

**The palette has to grow a cool neutral ramp before the backdrops can be posterized, and the 96
is Sean's number** (2026-11-05). That is a decision, not a fix, so it goes to him; this pass
changes no art.

**3. A stale claim, corrected.** Pass 739's "Next" and the queue's grade note both say
`spires/roost` renders at zoom 1.6 as the one `camera: wide` room, "the cheapest half" of the
pixel-density defect. It does not: the Roost is 60 x 29 tiles, 960 x 464 world px, and the view at
the normal framing is 960 x 540, so `set_room_limits` clamps its framing to 1 and it renders at
zoom 2 like every other room. `test_the_roost_frames_the_storm_wide` already says so in a comment.
The queue note is corrected in this pass so the next one does not chase it.

## What changed

Design bible 12.184 (new) and 12.112; `shaders/atmosphere.gdshader`, `scripts/world/backdrop.gd`.

The valley mist (12.112) was the one gradient a backdrop draws at runtime: the fade deepened from
`AIR_FADE` to `AIR_MIST` down a continuous smoothstep, so every row of a sunlit zone's ridge and
mid layer was a shade of its own — an airbrush standing in front of the play field, the backdrop's
counterpart to the floor shade that pass 739 had just taken out of the rooms.

- **One step grid, one dither.** The band is cut into `Backdrop.MIST_LEVELS` steps and dithered
  between them on `MIST_GRAIN`-pixel blocks of the art's own grid. The step count is
  `DeepShade.LEVELS` and the block is `DeepShade.GRAIN` at tilegen's density (`D` 2), so the
  band, a room's shades (12.38) and a floor's falloff (12.183) are now one step count and one
  Bayer cell across the whole game.
- **The ends are untouched.** The top still takes `fade` exactly and the foot `mist` exactly, at
  any pixel: only the slope between them is quantised, so no zone's look moves at its extremes.
- **The mirror holds.** `shaders/atmosphere.gdshader` and `Backdrop.fade_at` / `Backdrop.mist_step`
  are the same maths, as they were before; `fade_at` takes the art pixel now and defaults to the
  origin, so every existing caller reads the band's step at (0, 0).

Only the Boughs have day air, so only its ridge and mid layers draw a band at all.

## Tests

`test_the_mist_band_is_dithered_steps_not_a_smooth_ramp` in `tests/test_backdrop.gd`: every pixel
of the band is on one of the steps, all six steps are used, two steps meet side by side down the
band (which flat bands could not do), the top takes the fade and the foot the mist at any pixel,
a row averages within three quarters of a step of the smooth ideal — what an ordered dither buys
with the accuracy it spends — and the step count and cell are a room's shades' at the backdrop
art's density.

Mutation-checked. Dropping the dither (`roundi(t * MIST_LEVELS)`) fails the mixed rows; keeping
the smoothstep fails both the step grid (7,424 pixels off) and the mixed rows.

`test_the_backdrop_art_is_off_the_master_palette` holds the audit above as a number, so the next
pass starts from a measurement and a layer that quietly gets dirtier fails.

Judged by eye at 1x and 2x in `boughs/canopy_bridge` and `boughs/sunlit_bough`, each against a
pinned shot of the same room before: the woods read as they did, with no banding and no visible
grain at either scale. The band spans 0.3 of fade, so its five steps sit 0.06 apart.

## The local suite's frame budgets on this PC

CI's `test` job is green (56m20s), and so is `mix`. The full local run failed four wall-clock
budget tests: `test_a_journey_after_the_end_stays_lean`,
`test_every_boss_fight_holds_the_frame_budget`,
`test_every_room_loads_and_settles_inside_the_budget` and
`test_every_foes_spoils_rest_in_its_room`. They are **not this pass**: the same four, run from a
worktree on unmodified `origin/main`, fail the same way on this PC, and each run names a different
set of slow rooms (`spires/sky_steps` 1,415 ms and `vorrhallow/flooded_hall` 1,039 ms on main;
`gym/gym` 2,427 ms and `trials/stillness` 2,336 ms on the branch) against a 500 ms budget. This
machine cannot hold them; CI can. `test_spires_rain_stays_cheap` failed only in the run that
shared the PC with a capture, and passes on a quiet one.

A pass that changes anything these budgets measure has to read them on CI, not here. Nothing in
this pass touches room loading: the change is four instructions in a shader, on two layers of one
zone.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The last runtime airbrush is gone and the whole game shares one dither, but the far and ridge layers still carry 112 to 640 off-palette colours each, and that waits on the palette. Three guardian bases wait on Sean's OK. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Four more instructions in a shader that already ran per backdrop pixel, on two layers of one zone. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.8.

## Next

**Waiting on Sean:** whether the master palette grows a cool neutral ramp (a 13th, taking it to
104), so the far and ridge layers can be posterized as the grade asks. `shots/haar-far-posterized.png`
is the evidence. Until that is answered the grade's second defect cannot be closed, and the next
pass should skip it rather than re-derive this.

The pass 738 grade's list, with the shades (739) and the backdrops' runtime gradient (740) now
answered and the backdrops' art blocked. Its remaining items, in its order: pixel density — the
`spires/roost` half of it is a stale claim (see the audit), so what is left is that Skyrend and
Snapcrown are drawn at two to three times the hero's feature size, and that the fight frames are
saved at 800 x 480 beside 1920 x 1080 room pictures, which reads as 2.4x magnification to a grader
looking at the set; the hero's silhouette; the three-band value policy; the corridor layouts; the
tilesets' corners; the shared outline and face rule; the lighting's direction; the hue monotony;
the shop's icons; and the foreground occlusion layer, which the grade calls the cheapest single
change that would buy depth, though `fore` and `hang` layers do exist in every zone — worth
checking what the grader was not seeing. One small mechanical item is still open from pass 733:
`fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png` frame both actors in the
bottom fifth of a crop clamped to a tall room's top.
