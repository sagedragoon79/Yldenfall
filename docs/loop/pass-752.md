# Pass 752: the blade is not swung where there is no room to step back from it

Date: 2026-12-18. No new notes from Sean (the four in `workbench/notes.json` are answered or
waiting on him). His standing item of 2026-12-10 is the queue's first, and this pass takes its
next turn: **the Everbloom's avatar** (`-- --practice=11`), for the third round. Guardian art is
still blocked at the limit of three bases waiting on his OK (the Haar Wyrm, Thane Vorrund and the
Drowned Warden), so this pass is mechanics and readability. No PixelLab generations or Autosprite
credits were spent (expected cost: none).

## Audit

Three asks ride on this round. Pass 741's: **is there a place in the arena where the answer the
fight is built on has no room to be played, and does anything there answer it instead.** Pass
744's: **where the answer is a blow and not a dodge, does the ceiling over the guardian leave room
to make it.** Pass 750's: **can the guardian be put, by anything other than its own walking,
somewhere a whole body does not fit.**

The last two are short. The throne hall is open from row 4 down to the floor at row 20, so the
avatar has at least 190 px of air over its head everywhere it can stand, and its one opening -
reeling 1.2 s from a parry, or spent 0.7 s after its burst, harmless to touch in both - can be cut
from behind or above wherever it stands; under the two hanging planks it still has 80 px, and
those planks are one-way, so a hero jumps through them to come down on its crown. And the avatar
is never put anywhere: its x moves only by its own walking and by its lunge, whose run is measured
and clamped to the hall's walls (`_measure_lunge`) and which ends on the first frame it touches
stone, so a drive at the throne's dais stops against the dais's face rather than inside it.

The first ask found the fight's one unanswerable blow. The avatar has four attacks and three of
them are answered by moving: the lunge by a jump, the pull by running against it, the rain by a
jump as the stab reaches. The **cleave** has one answer at this door. It is parryable, but the
practice kit for the throne (`BossPractice.KITS`) carries no shield, so at this door a parry is
not on offer: the answer is a step back out of the arc. A step back needs floor.

### The cleave in a corner

A scripted hero was stood at the hall's west end and against the west face of the dais - the two
places where he has stone (or the sealed doorway, which is stone while the fight lasts) at his
back - and the cleave was forced at him, at the 40 px the avatar actually walks to and at 60 px,
in both phases. Each answer the hall has was played from the tell's first frame, and the jump was
swept across every one of the 34 frames of the tell:

| Where he stands | Phase | Stand | Step back | Dash back | Jump |
| --- | --- | --- | --- | --- | --- |
| Open floor | 1 | 40 | clear | clear | clear at 6 of 33 timings |
| Open floor | 2 | 40 | clear | clear | **no timing of 34** |
| Back to stone | 1 | 40 | 40 | 40 | clear at 6 of 33 timings |
| Back to stone | 2 | 40 | 40 | 40 | **no timing of 34** |

Two things, then. The step back and the dash back have no floor in a corner, as a corner means.
And in the second phase **the jump is no answer to the cleave anywhere**, because the blade comes
back for a second swing: a hero who clears the first is caught as he lands. Suppressing only that
second swing puts the jump's window back, at 6 of the 25 frames of phase 2's shorter tell - which
is the proof it is the second swing and not the tell's length that closes it.

Together they leave phase 2's cleave in either corner with no answer at all: standing, stepping
back, dashing back and jumping at any of 34 timings each cost him the full 40 (20 through the
Evercrown's threat). The avatar closes to 30 px of a hero and the arc is 76 px wide, so there is
nowhere inside it to be.

## The fix

**It does not swing the blade where there is no room to step back from it.** `room_behind` (new)
measures the open floor behind the hero, away from the avatar, at the height of his own body, out
to the 48 px of `CORNER_ROOM` - which is all the step back needs - and counts the arena's own edge
as well as stone, because the hall's west end is a sealed doorway rather than a wall and a hero's
back is against it all the same. Inside that, he is `cornered`, and three things follow:

- **It heaves off.** In `walk` it keeps at `KEEP_OFF` (88 px, past the greatsword's reach) instead
  of closing to 30, and walks back out if it is nearer, as the Foreman's charge heaves off to
  arm's length since pass 743.
- **The cleave is passed over for the lunge** if it is still inside the blade's range when it
  chooses, so the blow it has at a cornered hero is the one a jump answers - and whose ground has
  been marked from the tell's first frame since pass 735.
- **The second swing does not come back** at a hero who is cornered by the time of the first.

Nothing else moved. Out in the hall, where the step back has floor, the blade comes out exactly as
before, at the same range, with the same tell and the same second swing below half health.

## Checks

`test_the_blade_is_not_swung_where_there_is_no_room_to_step_back` (new) pins what `cornered`
measures (48 px out in the hall, none against the west end, none against the dais's face), then
holds a hero in each corner for 10 s in each phase: the blade is never swung, the avatar is seen
past its reach, it answers him at least twice with what he can answer, and holding the corner
still costs him. Then, on open floor in both phases, it cleaves as before and the step back clears
it while standing in the arc does not; and cornered in phase 2, the first swing is its last.

Mutation check, in four halves. With the choose guard removed, the blade is swung in all four
corner-and-phase cases. With the heave-off removed, it stands at 70 and 79 px instead of 88. With
the second swing's guard removed, the last check fails. And with the sealed edge no longer counted
as a wall, the west end reads as 48 px of room and the whole corner goes back to being cleaved -
which is the audit's original reading, before the seal was accounted for.

The rest of `test_avatar_arena.gd` passes unchanged, including the plank and dais camps, the
rain's line, the lunge's mark and `test_everbloom_avatar_swings_twice_below_half`.

## Also

- `docs/art/guardian-briefs.json` carries the rule in the cleave's effect and counter and in both
  phase notes.
- No workbench picture changed: nothing in this pass draws. The hall, the avatar and the lunge's
  mark are as they were.
- README's playtest link already points at `sagedragoon79/Yldenfall`; nothing to change there.
- **The guardian-tell canary flaked once.** The first full run of this pass failed
  `test_every_guardian_tell_is_heard_as_it_starts` on `snapcrown:bite_tell` - the 25 s fight it
  plays never reached the bite, and Snapcrown enters it as `set_state(pick + "_tell")`, which the
  static scan cannot read, so an unreached bite fails the test. Nothing in this pass touches
  Snapcrown, whose picks hold no randomness at all (`_choose` reads only the distance and the
  leaf). Run alone it passed; the second full run passed 46,264 checks with none failed, and CI
  passed. It is the same canary that caught real faults in passes 744 and 750 and the same
  sensitivity to the run's order that pass 750 recorded: worth watching, since a canary that cries
  once for nothing is a canary the loop learns to ignore. If it cries again, what to find out is
  why that fight's hero ends up outside `BITE_RANGE` or over the leaf, since one of those two is
  the only way the bite is not chosen.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged outside the throne hall. |
| World and level design | 15 | 99 | Unchanged. No tile moved: the hall's corners are the hall, and it is the guardian that gives way in them. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer, and three guardian bases wait on his OK. |
| Bosses | 10 | 99 | The last fight's first form had one blow that, cornered in its second phase, could not be answered by any input the game has. It now keeps off a hero it would corner. |
| Systems | 10 | 99 | "Room behind the hero for the answer" is a measure any guardian with a stepped-back-from blow can read, and it counts a sealed door as the wall it is. |
| Audio | 5 | 99 | Unchanged: the blade is still heard drawn back. |
| Stability and performance | 5 | 99 | Twelve solid-cell probes on each walk frame and each choice, at most. |
| Story and world | 5 | 99 | Truer: a duellist who came down off its throne to fight does not pin a man to a wall he cannot leave. |

Weighted: 98.8.

## Next

The standing guardian item's third round goes on with **the Everbloom's veins**
(`-- --practice=12`): play them on the new movement, fix what the jump and the one-wall rule break
in the shaft, sharpen one attack's tell or pattern, and ask this round's three questions of them.
Open for the veins from pass 718: the core's code drawing is crude, on the top ledge a step is a
poor answer to a flat line, and there is no fight frame of them on the workbench. Open for the
avatar after this pass: its code drawing is still far below its hall - the pass 738 grade calls it
a horned box with a straight-line beam - and it has no fight frame on the workbench either (the
tell frame crops the hero out).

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
