# Pass 749: the king lies where he is drawn

Date: 2026-12-18. No new notes from Sean (the four in `workbench/notes.json` are answered or
waiting on him). His standing item of 2026-12-10 is the queue's first, and this pass takes its
next turn: **Thane Vorrund** (`-- --practice=8`), for the third round. Guardian art is still
blocked at the limit of three bases waiting on his OK (the Drowned Warden, the Marsh Hag
Matriarch and the Bark Knight Captain), so this is the code drawing and readability. No PixelLab
generations or Autosprite credits were spent.

## Audit

Two asks ride on this round. Pass 741's: **is there a place in the arena where the answer the
fight is built on has no room to be played, and does anything there answer it instead.** Pass
744's: **where the answer is a blow and not a dodge, does the ceiling over the guardian leave
room to make it.**

The hall's answer is a blow: hold the shards with the Stillstone, climb them, and strike down on
the crown. That answer has room everywhere it is asked for. The three shards rise 24, 72 and
120 px west of the dais, the crown is the fourth step at `THRONE_STAND`, and the vault stands
98 px over it (arena top y 64, the crown about y 162), so there is no corner of the hall where
the stair cannot be climbed or the down-blow cannot be swung. The dais's top is thorned while he
wards, so the short way up it is paid for. Nothing there needed moving.

What the hall does badly is say things. The state lineup
(`res://tools/art/lineup.tscn -- --only=thane_vorrund`) and the fight frames put two of them side
by side:

| What the fight means | What the hall says |
| --- | --- |
| Thrown from the throne, he lies open at the dais's foot - the one moment the whole phase is played for | He is drawn standing, a lowered axe apart from his idle; and the box every blow is tested against is the same 34x62 standing column |
| The cracked king's spike line runs 122 px along the floor and must be jumped | It is told by the same raised axe as the chop, which is answered by a parry where you stand, and nothing on the ground says how far the line comes |

The second is the only aimed move of this round's thirteen guardians left without a mark from its
tell's first frame. The first is the open note carried since pass 714.

## The fix

**The thrown king lies down.** For `fallen` the whole figure is drawn turned a quarter turn
(`LIE_ALONG`, `LIE_BACK`): crown toward the hall, boots toward the throne he was knocked from,
his back on the stones, his axe knocked out of his hands and lying on the stones past his boots.
A quarter turn keeps every rect square to the pixel grid, so nothing smears. He is thrown west
off the dais's front whatever way he faces, so the pose does not mirror.

**And he is struck where he is drawn.** `Enemy.set_body_size` (new, and usable by any foe whose
shape changes with its state) resizes the body and the box with it, keeping its feet where they
are. Entering `fallen` sets `LYING`, which is `STANDING` exactly on its side - 62 x 34 - and
leaving it sets `STANDING` back. The hero's blows are a physics query against that box, so until
now a swing at the lying king could miss low and a swing at empty air 50 px over him could land.

**The burst says how far it reaches, and is aimed when the axe goes down.** `burst_spots()` is
now asked by both the burst and the mark it is told with, so the two cannot disagree, and
`burst_line()` is the ground they take: from the near edge of the first spike to the far edge of
the last, 122 px out in the open, stopping where the arena or the ground he stands on stops.
From the tell's first frame `_draw_burst_mark` lays a bar of crystal light that length on that
ground, a post at each end and the bead of each spike to come along it, in the manner of the
leap's mark (pass 732) and of Gloamweaver's landing (pass 729). `_burst` no longer faces the
player as it fires, so the line is aimed as the axe goes down: crossing behind him during the
tell takes the hero off it. And `burst_tell` is no longer drawn as `chop_tell` - the axe is
reversed, head down at his feet - so the blow that runs along the floor is not told as the blow
answered at arm's length.

| | Before | After |
| --- | --- | --- |
| The fallen king's pose | the standing pose, axe lowered | on his back, a quarter turn, axe on the stones |
| The box he is struck in while down | 34 x 62, standing | 62 x 34, lying |
| The top of that box over the floor | 62 px | 34 px |
| The burst's tell | the chop's raised axe | the axe reversed, head down |
| The ground the burst takes, marked from the tell | nothing | 122 px, a post each end, a bead per spike |
| Crossing behind him during the burst's tell | he turned, and the line followed | he does not turn; every spike stays on the aimed side |

## Tests

- `test_the_thrown_king_lies_where_he_is_drawn` (8 checks): he stands in the standing box, a blow
  on the crown throws him into the lying one, it is the standing box exactly on its side, his head
  comes below where it stood, and he stands again on his feet.
- `test_thane_vorrunds_burst_marks_the_ground_it_takes` (14 checks): out in the open the burst
  takes its whole line, the mark covers every spike and is no wider than what comes up out of it,
  it stands before a single spike exists, and a hero who crosses behind him during the tell is off
  the line.

Mutation checks: with the box left standing when he falls, 3 checks fail and report the old
34 x 62 column exactly; with the old re-aim at the blow and a mark a spike's half-width short,
7 fail, each naming a spike behind him.

## By eye

`shots/vorrund-fallen-and-burst.png`, the state lineup at 2x: the fallen king now reads at a
glance against all thirteen other states - a fifth of his standing height, crown west, boots
east, the axe on the stones beyond them. The workbench gets a new fight frame,
`fights/vorrund-burst-tell.png`: the cracked king with the axe reversed at his feet and the bar of
his spike line lying on the flooded floor between him and the hero, posts standing at both ends.
He had no fight frame of the burst before.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged outside the hall. |
| World and level design | 15 | 99 | Unchanged. No tile moved: the hall's answer had room everywhere it is asked for. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer and three guardian bases wait on his OK. The fallen pose is drawn out of the parts he already had. |
| Bosses | 10 | 99 | The opening the whole second phase is played for finally looks and hits like an opening, and the last aimed move of the thirteen that said nothing now says its reach. |
| Systems | 10 | 99 | `Enemy.set_body_size`: a foe's box can follow its pose, which no foe could do before. |
| Audio | 5 | 99 | Unchanged: the burst already cried as the axe went down. |
| Stability and performance | 5 | 99 | The burst's spots are built once per call where the old code rebuilt the line in place. |
| Story and world | 5 | 99 | Unchanged, and truer: the king who would not bend is seen on his back on his own flooded stones. |

Weighted: 98.8.

## Next

The standing guardian item's third round goes on with **the Likeness** (`-- --practice=9`): play
it on the new movement, fix what the jump and the one-wall rule break in the gate hall, sharpen
one attack's tell or pattern, and ask this round's two questions of it. Open for the Likeness from
pass 715: the shadow is drawn from the old hooded sheet and no longer matches the PixelLab hero it
copies, and the Arcana shadow backs off a landing's edge and climbs again. Open for Vorrund after
this pass: the fallen pose is the standing drawing turned, so his beard and robe hang as if he
were on his feet, and `dying` still ends with him upright.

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
