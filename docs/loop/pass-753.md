# Pass 753: the core is painted, and the shaft answers every line it draws

Date: 2026-12-18. No new notes from Sean (the four in `workbench/notes.json` are answered or
waiting on him). His standing item of 2026-12-10 is the queue's first, and this pass takes its
next turn: **the Everbloom's veins** (`-- --practice=12`), for the third round. Guardian art is
still blocked at the limit of three bases waiting on his OK (the Haar Wyrm, Thane Vorrund and the
Drowned Warden), so no PixelLab generations or Autosprite credits were spent (expected cost:
none). The art in this pass is code-drawn, which that limit does not touch.

## Audit

Three asks ride on this round. Pass 741's: **is there a place in the arena where the answer the
fight is built on has no room to be played, and does anything there answer it instead.** Pass
744's: **where the answer is a blow and not a dodge, does the ceiling over the guardian leave
room to make it.** Pass 750's: **can the guardian be put, by anything other than its own walking,
somewhere a whole body does not fit.**

The third is empty here. The core hangs in the vault at a fixed point (`BossArena` sets its
position and nothing moves it), the six veins are tiles of the room, and neither has a walk, a
lunge or a knockback: there is no force in the fight that puts any of them anywhere.

The other two were played, four scripted sweeps in the sealed shaft on the real controller:

| Sweep | Cases | Result |
| --- | --- | --- |
| Every ledge's two ends, both phases, a volley fired at a standing hero | 76 | all answered |
| Each vein's cutting spot, both sides where there is floor, both phases | 16 | all answered **without leaving the ledge** |
| A volley fired at every sixtieth of a second of each of the climb's 18 legs, single and fanned, both phases | 918 | all answered |
| The same, with the answer begun 0, 6, 12 or 18 frames after the line is drawn | | all answered |

So the arena holds. Three things the sweeps turned up are worth writing down, because they are
the shape of this fight and not faults:

- **Three of the six veins sit at the end of their ledge** (the two in column 21 at its east end,
  the one in column 14 at its west), so they are cut from one side only, and the answer to a
  volley taken there has to go *inward* along the ledge. It has floor: a step and a dash both
  clear the line at every cutting spot in both phases without leaving the ledge, and at three of
  the six a jump does too.
- **A hero who flies the jump he lined up is burned on 186 of the 306 firing moments of the
  climb**, and on five of the eighteen legs at every one of them - the legs whose leap rises
  within a few pixels of the core's own axis, where he climbs the lance. A sideways correction
  in the air always answers it, including one begun as late as 18 frames into the tell, so the
  line is readable; but it is the fight's steady tax, and it is worth knowing it is deliberate.
- **The fanned pair of the second phase is gentler in the air than the single beam** (38 of 306
  against 186), which is the opposite of what "stand still between them" suggests: the gap it
  leaves is wide enough that an arc usually passes through it.

The second ask is answered by the first sweep's companion: every vein is cut from the ledge two
rows under it (pinned since pass 718), and the shaft is open above every one of them, so the
blow the fight is built on always has room.

Nothing in the arena changed. The pass's work went to the one thing pass 718 left open that is
not blocked on PixelLab.

## The fix: the core is painted

The pass 738 grade called the Everbloom's core "a horned box with a straight-line beam", and
pass 718's own note said its code drawing was crude. It was the last smooth thing in the shaft:
`EvilCore` drew itself with two `draw_circle` calls and seven flat polygons in eight colours of
its own, hanging over a room whose ledges, stalk and veins are all painted in whole world pixels
on master palette ramps. It is painted now, on the veins' own pattern from pass 545 (bible
12.185):

- **Three materials, three ramps**: seven petals of black stillglass (crystal-0 to crystal-3), a
  bulb of flesh (crystal-0 and ember-0 to ember-3), and a lens of crystal in a socket (sky-1 to
  sky-7), with one night-0 outline closing every shape. `EvilCore.TONES` is seventeen master
  values and no colour of its own.
- **Lit as a ball, not as a fan**: round bodies take their normal in three dimensions (`_ball`).
  A two-dimensional normalize gives every point on a ray out of the centre the same tone, which
  is a fan of flat wedges, and that is what the first attempt looked like. Four even bands of
  wine over the bulb, with the hottest tone a specular of about fifty pixels (`SPECULAR`) rather
  than a cap: the shaft is dark and the core is in it.
- **Black glass is lit on its edges**: a petal keeps its body deep and catches the light on its
  ridge and its lit outer edge only, a step brighter past the halfway point and again at the tip.
- **Stepped light over a baked body**: the body is baked once (`build_image`, with a near-white
  twin for the frame a cut vein flashes it); the pupil goes where the eye looks, a heartbeat runs
  out through the flesh and dies at the bulb's rim without crossing the lens, and the light
  gathering for a beam rings the pupil instead of filling it, all at `STEP_FPS` (10 fps).

The fight, the hitbox, the beams and the veins are untouched.

## Checks

`tests/test_everbloom_core_art.gd` (new, on the pattern of `test_light_vein_art.gd`): every tone
is a master palette value and there are no more than twenty of them; the baked body is closed
pixel art with no blended or off-palette pixel; the bulb is lit as a ball (the lit shoulder
lighter than the shaded, the tone turning along a ray out of the middle, four tones or more, the
hottest a specular under a twentieth of the ball); the petals are seven, reach past the bulb,
keep most of their glass black and brighten along the ridge toward the tip; and the living light
keeps to the core's own tones, follows the eye, runs outward through the flesh without crossing
the lens, and rings the pupil without filling it.

Mutation check, in five parts. A two-dimensional normal in `_ball` fails the ball (the tone no
longer turns along a ray, and the specular vanishes). `SPECULAR` at 0.80 fails as a cap (476 px
of 1,528). Petals lit by the half rather than the edge fail the black glass (0.29 of the glass
deep, against the 0.40 the check asks). A heartbeat that does not step round the lens fails six
times. And the old wine `#7a2448`, which is not a master value, fails the palette.

Judged by eye at 1x and 5x in `evercrown/veins`, against a shot of the old core taken from the
same frame of the same beam.

## Also

- `docs/art/guardian-briefs.json`: the veins' `look` carries the painted core.
- The workbench's `fights/core-beam-tell.png` is redone: it is the one picture the core is in.
- README's playtest link already points at `sagedragoon79/Yldenfall`.

## The room budget, and a bake that had to be bounded

The first full run failed `test_every_room_loads_and_settles_inside_the_budget` on
`evercrown/veins` at 607 ms against the 500 ms ceiling, and that one was real: `build_image`
swept the whole 117 x 66 rectangle once for each of the seven petals, about 270,000 edge tests,
and `build_white` called it a second time. The bake runs on the core's first `_draw`, which falls
inside the window that test measures. Each petal is scanned inside its own bounds now and the
white twin is derived from the image already built, which takes the bake to about 35,000 cheap
operations, and the room passed the second full run.

The budget check stayed noisy on this PC afterwards, and not on this pass's room: the second full
run put `haar/drowned_stair` at 507 ms and `spires/sky_steps` over the frame average, and three
later runs of the check alone named `evercrown/proving_scar`, `hearthroot/plaza` and
`trials/stillness`, none of which this pass touches and no two runs agreeing. The machine was
carrying twenty-odd idle MCP servers at about 60% CPU while they ran. This is the open item pass
746 recorded - every room loads in 113 to 435 ms against a design budget of 100, held only by a
500 ms test ceiling - and a loaded PC walks several rooms over that ceiling. **CI is the
authority for this pass's green.** Everything else in the suite passed: 50,364 checks with the
budget check the only failure.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged: nothing in the fight moved. |
| World and level design | 15 | 99 | Unchanged. The shaft was swept at every ledge end, every cutting spot and every frame of every leg, and holds. |
| Art cohesion | 15 | 98 | The last smooth body in the Evercrown's shaft is painted on the master ramps like everything round it. The heart one room on is the same flower and is still smooth, so the gap has moved rather than closed. |
| Bosses | 10 | 99 | Unchanged in play; the guardian the player stares up at for the whole climb now looks like the game it is in. |
| Systems | 10 | 99 | `_ball` is a lighting measure any code-drawn round body can take, and the baked-body-plus-stepped-light pattern is now used by two of the Evercrown's three. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | The body is two baked textures built once per run and the per-frame work is three short cell lists, but the first bake was wide enough to put the shaft over the 500 ms load ceiling until it was bounded to each petal's box - the clearest sign yet that the 100 ms budget has no headroom left. |
| Story and world | 5 | 99 | Unchanged, and truer to the brief: an eye-flower of stillglass rather than a maroon disc. |

Weighted: 98.8.

## Next

The standing guardian item's third round has now been round all thirteen. **The fourth round
starts with the Haar Wyrm** (`-- --practice=1`). Ask of each guardian this round, from what this
pass found: **does the fight tax the player for something he cannot read** - a line along his own
way, a blow with no tell of its own - and if so, say it or drop it.

Open for the veins after this pass: nothing in the arena. The core's drawing is done; what is
left of the Everbloom is the heart (`evercrown/heart`), which is the same eye-flower drawn the
same smooth way, and the avatar, whose code drawing the pass 738 grade also calls out. Painting
the heart is the next code-drawn art item and should take the core's own `_ball`, `build_image`
and stepped light.

Still first among the things this loop knows and has not done:

- **The 100 ms design budget** (pass 746): every room loads in 113 to 435 ms against a budget of
  100 (14), held only by a 500 ms test ceiling.
- **Waiting on Sean**, unchanged since pass 740: whether the master palette grows a 13th ramp of
  cool neutrals (96 -> 104), so the far and ridge backdrop layers can be posterized as the grade
  asks. `shots/haar-far-posterized.png` is the evidence.
- Otherwise the pass 748 grade's list in its order: the value break between what can be stood on
  and what cannot; the foes' inconsistent craft; the combat frames' lack of impact language.
  Still open from pass 733: `fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png`
  frame both actors in the bottom fifth of a crop clamped to a tall room's top.
