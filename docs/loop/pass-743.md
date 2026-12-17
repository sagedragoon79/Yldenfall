# Pass 743: the corner it would not get out of

Date: 2026-12-17. No new notes from Sean (the four in `workbench/notes.json` are all answered or
waiting on him). His standing item of 2026-12-10 is still the queue's first and this pass takes
its next turn: **the Foreman** (`-- --practice=3`), for the third round. Guardian art is blocked
at the limit of three bases waiting on his OK, so this is mechanics and readability. No PixelLab
generations or Autosprite credits were spent.

## Audit

This round's ask, set by pass 741: **is there a place in the arena where the answer the fight is
built on has no room to be played, and does anything there answer it instead.** Pass 742 added:
**where a guardian strikes through ground the hero is standing on, is the ground he is standing
on the ground that is marked.**

The Foreman's hall has one place a hero cannot leave: the last 23 px of floor at either end, his
back to a sealed door. Everything the fight is built on assumes he can give ground — the pound is
"walked out of" (`test_the_pound_is_walked_out_of_and_its_wave_hopped`), the plod closes at
45 px/s against his 165, and the charge is jumped with 70 to 150 px of closing gap. Played there
on the new movement, with the hero cornered and taking no action, the fight stopped being a fight:

| What happened | Frames | What it cost |
| --- | --- | --- |
| The charge runs him down and crashes into the door at his back | 177 | 20 |
| It slumps there, harmless, inside him (bodies 10 px apart) | 180 to 331 | 0 |
| Risen, its rock takes him every 0.8 s through walk, both tells and the pound | 333 onward | 20 each |
| Its next charge meets the wall it is already against, and it is stunned again | 577 to 584 | - |

Twenty seconds of that cost 300, and none of it was a blow he could read. The cause is arithmetic:
the two bodies want 48 px of floor (its 34, his 14) and the corner leaves 23, and the plod's stop
distance was 24 px centre to centre, which is exactly the two bodies touching. Anywhere else that
is harmless, because the hero gives ground himself; in the corner the charge puts the golem inside
him and nothing takes it off again.

The second half of the ask found the other gap. The pound is the one blow it makes with the hero
within arm's reach, and **nothing on the ground said where it landed** — it was read off the
raised arms alone. Every other blow in the game has been marked since pass 726, and the Foreman's
own falling rocks were marked in pass 727; its own close blow was not.

## The fix

**It will not stand inside him** (`Foreman.TOUCH` 24, `WALK_GAP` 40). At a touch it heaves off
over its next walk until it has a body's width of air, then attacks from there. In the open hall
nothing changes: the hero is faster than the plod and never lets it inside him, and the stop
distance it closes to is the same 40 px the pound still reaches across.

**The pound marks the ground it crushes** (`Foreman.pound_mark`): the slam's own 56 px, on the
surface it stands on, at full width from the tell's first frame — a shadow under a bright bar,
with a post at each end as high as the fists reach (30 px). The posts are the point in the corner:
the step that answers the pound everywhere else has nowhere to go there, and what answers it
instead is a jump over a 30 px blow. `shots/foreman-pound-mark.png` is the frame, and the
workbench's Fights tab has it from now on (`foreman-pound-tell` in `capture_all.py`).

Played again in both corners, with the golem's gap kept: its rock is off him between blows, the
pound is jumped, and the charge from arm's length is jumped with the press anywhere from 0.33 to
0.73 s into the tell.

## Tests

- `test_a_cornered_hero_is_not_pinned_by_its_rock` (new): both corners, the real controller in the
  sealed hall. The charge runs him down and the golem slumps inside him; risen, one walk takes it
  off him to 40 px at one touch at most; standing in the corner he then loses nothing to its rock
  between blows; the pound it makes from there is marked under his feet; a step away from it moves
  him under 4 px; a jump clears the fists; and four presses across half a second of the charge's
  tell each clear the charge.
- `test_the_pound_marks_the_ground_it_crushes` (new): facing either way, the mark is the strike's
  own 56 px at the strike's x, lies on the ground the golem stands on, and does not move or grow
  through the tell. A hero a pixel past its far edge is missed; a pixel onto it he is struck.
- Mutation checks. With the heave removed (`if _heaving` never taken) the corner test fails four
  checks: the walk leaves it 10 px from him and he loses 40 rising and 20 more standing still, in
  both corners. With `pound_mark` grown through the tell (8 px to 56, as the old rockfall shadow
  grew) the mark test fails five checks, the strike's own width and the far edge among them.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged outside the hall. |
| World and level design | 15 | 99 | Unchanged. The corner is the room's, and no tile moved: the golem keeps out of it. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer and three guardian bases wait on his OK. |
| Bosses | 10 | 99 | A cornered hero was pinned and ground down by a rock he could not answer, and the one blow made at arm's reach said nothing about the ground it took. Both read now. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. The mark rides the pound's own tell groan. |
| Stability and performance | 5 | 99 | Unchanged - one rect, two bars and two posts, on one guardian, during one tell. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.8.

## Next

**Waiting on Sean**, unchanged since pass 740: whether the master palette grows a 13th ramp of
cool neutrals (96 -> 104), so the far and ridge backdrop layers can be posterized as the grade
asks. `shots/haar-far-posterized.png` is the evidence, and until it is answered the grade's second
defect cannot be closed.

The standing guardian item's third round continues: **Durgan** (`-- --practice=4`) is next, whose
open notes from pass 728 are that the dive's ring is on the floor while a hero on a ledge is
missed, and that nothing joins the hull's slam to the far ledge but the bars. The ask stands as
passes 741 and 742 set it.

Still open for the Foreman, and now the most visible of them: **its sprite stands 67 px wide over
a 34 px body**, so at the 40 px it keeps from the hero the two figures still overlap on screen
(`shots/foreman-pound-mark.png`). The gap it keeps is honest; the drawing is not. Also open from
pass 727: a second falling rock can hang 40 px from the hero's, and the thrown boulder has no
landing mark.

Otherwise the pass 738 grade's list in its order: pixel density; the hero's silhouette; the
three-band value policy; the corridor layouts; the tilesets' corners; the shared outline and face
rule; the lighting's direction; the hue monotony; the shop's icons; and the foreground occlusion
layer. One small mechanical item is still open from pass 733: `fights/likeness-heavy-tell.png` and
`fights/vorrund-leap-tell.png` frame both actors in the bottom fifth of a crop clamped to a tall
room's top.
