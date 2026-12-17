# Pass 745: the opening she never left within reach

Date: 2026-12-17. No new notes from Sean (the four in `workbench/notes.json` are all answered or
waiting on him). His standing item of 2026-12-10 is still the queue's first and this pass takes
its next turn: **the Gloamweaver** (`-- --practice=5`), for the third round. Guardian art is
blocked at the limit of three bases waiting on his OK (the Drowned Warden, the Marsh Hag
Matriarch and the Bark Knight Captain), so this is mechanics and readability. No PixelLab
generations or Autosprite credits were spent.

## Audit

This round's ask, set by pass 744: **where the answer the fight is built on is a blow and not a
dodge, does the arena leave room to make it.**

The Gloamweaver's answer is a blow. Her lanterns break in one hit each, and the one opening the
fight is won through is the 1.3 s she lies fallen after a drop or a cut strand, at 1.5x damage
(bible 8.3). Pass 729 closed the high ledge as a perch: a hero standing more than 100 px over the
floor sends her up her thread, and she hunts him from the vault with the web and the drop. What
it did not ask was where those two put her.

Measured in the sealed chapel, with the hero standing on the high ledge (the plank at y 176,
144 px over the floor):

| What she does | Where she ends | What he pays | The opening, from the ledge |
| --- | --- | --- | --- |
| Drop, told over him | the floor, y 302 | 28, her touch at y 129 as she passes | 0 cuts, 0 health |
| Ride, down a taut strand | the floor, y 302 | 28 | 0 cuts, 0 health |
| Drop, on the chapel floor | the floor | 28, the landing | 5 cuts, 69 health |

Both of them fell **through** the plank he was standing on, to the floor 130 px below his feet.
So the hero was charged her touch (18) as her body passed him instead of the landing's 20 - the
pass 711 rule that the landing is the blow and the body is not, read backwards - and then the
opening lay 130 px under him, where his blade has nothing to reach. The ledge was no perch and no
fight either: it was a place to be chipped at and handed nothing back. The ledge's own landing
mark said as much and was honest about it, marking the plank she would pass through on her way
somewhere else.

## The fix

**What comes down from the vault ends on the ground he is standing on** (`Gloamweaver.landing_ground`,
`_land_y`, `STANDS_ON` 3). The drop and the ride come to rest on the plank under the hero's feet
where their landing is over its run, and on the chapel's floor otherwise. A hero on the floor
under a plank is still come down on through it, marked on both, exactly as before.

Three things follow, and nothing else moves. No tile changed, no number of the fight's own changed,
and on the chapel floor the fight is what it was.

- **The landing is the blow.** Falling, she does not hurt to touch (`drop` and `ride` join `limp`
  in zeroing `contact_damage`), so what hits a hero who stands under her is the landing's 20 in a
  60 px span, once, and not a touch on the way past. Landing a ride she is on her legs again from
  that frame, as she was.
- **She lies open where she lands.** On the plank, inside the blade of a hero who never leaves it:
  5 cuts and 69 of her 260 health, measured, against the 0 and 0 of before and the 5 and 69 the
  same opening gives on the floor. Stepping off the mark still answers the drop at every timing
  tried, and leaves that same opening - the trade on the high ledge is now a real one.
- **Off a plank she goes back up her thread.** A plank is nothing to stalk from, and she would
  have stood in the air on it; `on_plank()` sends her to the vault out of `dropped` and `recover`
  instead, in every phase.

**The mark tells the truth.** `landing_marks()` marks the ground she will stop on first, then any
plank she comes through to reach it (before, the floor first and every plank below her). On the
high ledge that is one mark, under his feet, where there were two; on the floor under a plank it
is still two. And the beads of dew that run down the mark's edges now end on that ground rather
than running on to the floor through it. The workbench's `fights/gloamweaver-drop-tell.png` is the frame, recaptured after the merge.

This is Gnarlmaw's pass 742 question answered the other way. His head drives the whole way from
the ceiling to the floor, so every surface it passes is marked and none of them stops it; she is
aimed at a man on a thread, so she stops where he is.

## The test

`test_what_comes_down_ends_on_the_ground_he_stands_on` (16 checks) stands a hero with the
Featherstep Boots on the high ledge and on a side ledge, counts what hits him and in which state,
reads the mark, punishes the opening without leaving the plank, steps off the mark at three
timings, holds the floor-under-a-plank case, and rides the strand down onto the plank.
`test_the_high_ledge_is_no_perch`'s two mark assertions were rewritten to the new rule in the same
change. Mutations: with the drop falling to the floor again, 9 checks fail; with her touch live
through the fall, 1.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged outside the chapel. |
| World and level design | 15 | 99 | Unchanged. No tile moved; the high ledge is now worth standing on rather than worth avoiding. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer and three guardian bases wait on his OK. |
| Bosses | 10 | 99 | On the ledge the fight's one opening went from out of reach to 69 of her 260, and the blow that reaches the hero there is the landing it is drawn as, not a body passing him. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. The landing's heave plays where she lands. |
| Stability and performance | 5 | 99 | Unchanged - one mark fewer on the common case, and a ledge walk at each drop's tell. |
| Story and world | 5 | 99 | Unchanged. A thing that hangs by a thread and aims at a man comes down on him, not past him. |

Weighted: 98.8.

## Addendum (2026-12-17): merged after pass 746

This pass sat open for two passes. Its CI blocker was never its own: the room-load check went red
in pass 739 and pass 746 fixed it. By then the branch no longer merged, because passes 745 and 746
both wrote `docs/design-bible.md` and `workbench/tasks.json`.

Main was merged into the branch rather than the branch rebased onto main, so nothing already pushed
was rewritten. Both sides of the bible are kept: 745's landing rule in the Gloamweaver's section
(`What comes down ends on the ground he stands on`) and 746's performance work (`Drawn as runs, not
blocks`, and 12.183). `workbench/tasks.json` is workbench state, not code, so main's copy was taken
whole. Nothing in the fight itself conflicted, and `scripts/bosses/gloamweaver.gd` and
`tests/test_gloamweaver_arena.gd` are byte for byte what the pass wrote.

## Next

**Waiting on Sean**, unchanged since pass 740: whether the master palette grows a 13th ramp of
cool neutrals (96 -> 104), so the far and ridge backdrop layers can be posterized as the grade
asks. `shots/haar-far-posterized.png` is the evidence, and until it is answered the grade's second
defect cannot be closed.

The standing guardian item's third round continues: **Snapcrown** (`-- --practice=6`) is next. The
ask stands as passes 741 to 745 set it: play it on the new movement, fix what the jump and the
one-wall rule break in its arena, sharpen one attack's tell or pattern, and ask where the answer
the fight is built on has no room to be played.

Still open for the Gloamweaver, and left for her next round: **a hero who slashes without pause
cuts every web** (pass 729). The strand parts to any blade in motion, so mashing answers her whole
vault repertoire for free, and the cut is meant to be the read it rewards. Her ride, her limp fall
and her shiver still have no poses of their own, which is Autosprite work and stays reserved
(bible 13.2).

Otherwise the pass 738 grade's list in its order: pixel density; the hero's silhouette; the
three-band value policy; the corridor layouts; the tilesets' corners; the shared outline and face
rule; the lighting's direction; the hue monotony; the shop's icons; and the foreground occlusion
layer. One small mechanical item is still open from pass 733: `fights/likeness-heavy-tell.png` and
`fights/vorrund-leap-tell.png` frame both actors in the bottom fifth of a crop clamped to a tall
room's top; and one from pass 744: `fights/durgan-stomp-tell.png` is captured 24 frames into a
42 frame tell, where the warning is at its faintest.
