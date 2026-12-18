# Pass 751: the trident goes across the water, not down into it

Date: 2026-12-18. No new notes from Sean (the four in `workbench/notes.json` are answered or
waiting on him). His standing item of 2026-12-10 is the queue's first, and this pass takes its
next turn: **the Drowned Warden** (`-- --practice=10`), for the third round. Guardian art is
still blocked at the limit of three bases waiting on his OK (the Haar Wyrm, Thane Vorrund and the
Drowned Warden, whose own base is one of the three), so this pass is mechanics and readability.
No PixelLab generations or Autosprite credits were spent (expected cost: none).

## Audit

Three asks ride on this round. Pass 741's: **is there a place in the arena where the answer the
fight is built on has no room to be played, and does anything there answer it instead.** Pass
744's: **where the answer is a blow and not a dodge, does the ceiling over the guardian leave
room to make it.** Pass 750's: **can the guardian be put, by anything other than its own walking,
somewhere a whole body does not fit.**

The last two are short. The Wellspring is open from row 2 down to the water at row 20, so a hero
on an island, a step, a ledge or the plank has at least 180 px of air over his head, and the
fight's one opening - it hangs streaming for 1.3 s after a geyser, or reels 1.4 s from a parry,
harmless to touch in both - can be cut wherever it stands or hangs. And the Warden is never put
anywhere: its x moves only by its own wading and by the stalk under the water, both clamped to
its lane (`_keep_in_lane`), and it carries `collision_mask = 0`, so nothing can push it into
stone. At the lane's two ends its drawn body does overlap the pool's end wall, which is the
backlight question the grade already has open against the Haar Wyrm; no body is ever stuck.

The first ask found the fight's one unanswerable blow. A scripted hero was stood still at sixteen
places - both ledges' backs and inner ends, both steps, both islands' ends, the plank's ends and
middle, and the water at either end of the pool - for 16 s in each phase. Every stone spot cost
him between 128 and 264. The water at either end of the pool cost 316 in phase 2 and **376** in
phase 3, half again as much as anywhere else, and he could not be moved out of it: wedged against
the end wall, he drifted across nine pixels in 16 s.

### The thrust at a swimmer

Played out, that is the **thrust**, and the water's answer to it does not work. The fight gives
three answers: parry it, back out of its reach, or jump the line. A swimmer has none of the three
- he cannot jump out of water, and in the pool he cannot outswim the wade - so the answer the
Wellspring is built on is the one the wave teaches (6.8): **dive**. The thrust was forced at a
hero in the water at three places, in every phase, with Down held from the tell's first frame:

| Where he floats | Phase 1 | Phase 2 | Phase 3 |
| --- | --- | --- | --- |
| The open pool | the dive clears it | hit | hit |
| The pool's west end | hit | hit | hit |
| The pool's east end | hit | hit | hit |

Eight of the nine, and the one that worked was the slowest tell in the most open water.

`_aim_at_player` takes the aim at the hero's **body centre**, and a floating body's centre sits
49 px under the surface while the Warden's fist is 78 px over it. Against a swimmer, then, the
trident is not drawn level across the pool at all: it is cocked downward, and the 150 px drive
plunges **92 px under the surface** at the pool's ends, where the lane stops against the wall and
the hero cannot be further out - so the line stands nearest to vertical there. The aim also
tracks him until it locks, `AIM_SET` (0.25 s) before the blow, so a hero who begins his dive as
the tell begins **drags the line down with him** and then has only that quarter second to leave a
line aimed at where his dive took him. In phase 1's 0.6 s tell, out in the open pool, 0.35 s of
free sinking is enough; in the 0.45 s tell of phase 3 it is not, and at either end of the pool no
dive at any depth leaves a line that goes deeper than he can sink. A trace of one of them: the
hero's body at 392..446, the trident's tip at (279, 412), the tines still going down.

## The fix

**The drive stops at the water.** `thrust_reach` (new) is the trident's reach cut short where the
tines would go more than `THRUST_DEPTH` under the surface - 24 px, `TidalWave.DEPTH`, which is
already what this game means by under the water, since it is the depth a body has to be at to be
beneath a wave. Aimed up or level it is the full 150 px and nothing changes. Aimed down into the
water the drive ends at the water, so a hero under the surface is under the blow, and there is no
deep tip left for a diving hero to sink onto.

The same reach carries the mark and the drawing, so what is shown is what lands: `thrust_line`
(the line of spring light that runs out when the aim sets, and its bright end mark) and the drawn
trident's own shaft both end where the drive does. `_thrust_hits` probes to it.

Nothing else moved. The aim still tracks until the lock; the tell is the same length; a hero
floating still at the surface is still struck for 18 (36 through the Wellspring's threat), because
the line reaches a hand's breadth under the surface and a float sits deeper than that only once it
has begun to sink. And it still chooses the thrust at a swimmer, so no place in the pool goes
unanswered.

## Checks

`test_the_thrust_is_driven_across_the_water_and_dived_under` (new) forces the thrust at a hero
floating in the open pool and at each end of it, in all three phases. Floating still, it costs
him, and the line reaches no more than `THRUST_DEPTH` under the surface; diving from the tell's
first frame, it costs him nothing. Then, with him on an island, the drive still runs the
trident's whole reach.

Mutation check, in two halves. With `_thrust_hits` put back to the uncapped `THRUST_REACH`, the
seven cases above that used to be hits fail again - every phase at both ends of the pool, and
phase 3 in the open - and only phase 1 in the open pool passes, which is the one case that worked
before. With `thrust_line` put back instead, the depth assertions fail at 51 px under the surface
in the open pool and 90 px at its ends, which is the plunge the audit measured.

The rest of `test_warden_arena.gd` passes unchanged, including
`test_the_thrusts_aim_sets_a_quarter_second_before_the_blow_in_every_phase`, whose hero stands on
an island where the cap does not bind.

## Also

- No new workbench fight frame. The Warden's water vantages cannot be captured at all:
  `BossArena` starts the fight on `p.is_on_floor()` (boss_arena.gd:117), and a swimmer is never on
  a floor, so `--shot-at` in the pool leaves the Warden dormant and the capture times out. Every
  Wellspring frame has to be taken from stone. `fights/warden-wave-tell.png` is unchanged and
  still the guardian's frame.
- `docs/art/guardian-briefs.json` carries the cap in the thrust's tell, effect and counter, and
  the counter now names the dive as the water's answer to it.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged outside the Wellspring. |
| World and level design | 15 | 99 | Unchanged. No tile moved: the pool, its ends and its headroom were already right. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer and three guardian bases, the Warden's among them, wait on his OK. |
| Bosses | 10 | 99 | The one blow in the game's hardest fight that a player in the water could not answer at all can now be answered the way the water teaches, in every phase and at both ends of the pool. |
| Systems | 10 | 99 | A reach cut at the water is the general rule for any blow driven into it, and the mark, the drawn weapon and the hitbox all read it from one place. |
| Audio | 5 | 99 | Unchanged: the trident is still heard drawing back. |
| Stability and performance | 5 | 99 | One division added per frame of a thrust. |
| Story and world | 5 | 99 | Truer: a trident is driven across the spring, not harpooned down into the water the Warden was built to keep. |

Weighted: 98.8.

## Next

The standing guardian item's third round goes on with **the Everbloom's avatar**
(`-- --practice=11`): play it on the new movement, fix what the jump and the one-wall rule break
in the throne hall, sharpen one attack's tell or pattern, and ask this round's three questions of
it. Open for the avatar from pass 735: its code drawing is far below its hall, and the grade
calls it a horned box with a straight-line beam. Open for the Warden after this pass: its art
waits on Sean's OK of the base, and no frame of its fight can be taken from the water while the
arena starts on a floor.

Still first among the things this loop knows and has not done:

- **The 100 ms design budget** (pass 746): every room loads in 113 to 435 ms against a budget of
  100 (14), held only by a 500 ms test ceiling. With it, the floor shade's 27,265 rects in the gym
  and `_deep_solids()` / `_haunch_cells()` rebuilt three and five times in one `Room.build`.
- **Waiting on Sean**, unchanged since pass 740: whether the master palette grows a 13th ramp of
  cool neutrals (96 -> 104), so the far and ridge backdrop layers can be posterized as the grade
  asks. `shots/haar-far-posterized.png` is the evidence.
- Otherwise the pass 738 grade's list in its order: pixel density; the hero's silhouette; the
  three-band value policy; the corridor layouts; the tilesets' corners; the shared outline and face
  rule; the lighting's direction; the hue monotony; the shop's icons; and the foreground occlusion
  layer. Still open from pass 733: `fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png`
  frame both actors in the bottom fifth of a crop clamped to a tall room's top.
