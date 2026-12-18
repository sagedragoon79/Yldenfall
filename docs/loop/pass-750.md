# Pass 750: the shadow comes out of the glass onto ground it can stand on

Date: 2026-12-18. No new notes from Sean (the four in `workbench/notes.json` are answered or
waiting on him). His standing item of 2026-12-10 is the queue's first, and this pass takes its
next turn: **the Likeness** (`-- --practice=9`), for the third round. Guardian art is still
blocked at the limit of three bases waiting on his OK (the Haar Wyrm, Thane Vorrund and the
Drowned Warden), and the Likeness's own open art note - that the shadow is drawn from the old
hooded sheet and no longer matches the PixelLab hero it copies - is a base redraw that needs a
free slot, so this pass is mechanics and readability. No PixelLab generations or Autosprite
credits were spent (expected cost: none).

## Audit

Two asks ride on this round. Pass 741's: **is there a place in the arena where the answer the
fight is built on has no room to be played, and does anything there answer it instead.** Pass
744's: **where the answer is a blow and not a dodge, does the ceiling over the guardian leave
room to make it.**

The second has a short answer. Nothing in the Crown Gate is low. The hall's open rows run from
y 64 down, so a hero on a landing has 192 px of air over his head and one on the pit floor has
256, and the shadow can stand nowhere - the landings, the two 32 px steps, the floor - with less
than that over it. Every blow the fight's one opening asks for (it is spent or reeling for
0.6 s, and costs nothing to touch while it is) can be swung wherever the shadow happens to be
standing. Nothing needed moving.

The first found two, and they turned out to be one thing: **while it is the mirror the shadow
has no body and stands wherever your reflection falls, which at the hall's ends is inside
something.**

### The cut from behind

Hold still 2.2 s in phase 1 and the shadow sinks into the floor's reflection and comes up beside
you with its blade raised for 0.45 s. The blow's whole premise is that it rises *out of the floor
you are standing on*, because the answer to it is to step or jump off that floor - the answer
pass 715 tested and the brief gives. `_rise_behind` never looked at the floor. It took the hero's
x, subtracted 30 px the way he faced, clamped that to the arena, and set its feet at the hero's
own y. Nine spots along the hall, with a scripted hero held still at each, said what that comes
to at the edges:

| Where the hero stands | Where the shadow came up |
| --- | --- |
| The west corner, facing out of it | 12 px off, not 30: the clamp pulled it in, inside the door's seal and all but inside him |
| On a step, facing the landing | Buried in the landing's stone, two rows of it over the shadow's feet |
| On a step's or a landing's inner end, facing the hall | In the air over the surface two rows below, standing on nothing |
| The open pit floor | Correctly, 30 px behind him on the floor |

Three of the four are the question's corner, wall and ledge's end. In each the answer - read the
rise, step or jump off the ground it shares with you - could not be played: there was either no
shadow to read (it was inside the stone) or no gap to step into (it was on top of him).

### The glass breaking in the corner

The same blindness, one phase on, stops the fight dead. Stand with your back to the west wall and
your reflection stands at x 921 - inside the **Crown Gate's own stone** (a static body at x 904)
and hard against the **east door's seal** (x 928 to 960). That costs nothing while it is the
mirror, which has no collision. The frame you take it to half health it is given a body: the
engine throws it 22 px east out of the gate, into the seal, where every surface it touches is a
wall and none is a floor. `shatter` ends on `state_time >= SHATTER_TIME and is_on_floor()`, so it
never ends. The shadow stands in the doorway untouchable (`_modify_damage` returns 0 in
`shatter`) and motionless, and **the fight cannot be finished** - no death, no reset, nothing to
hit. A scripted hero in the corner sat watching it for 600 frames; it had not moved a pixel.

The band that does it is the width of the gate's own stone reflected: a hero anywhere from the
west seal out to about x 71 - the last two tiles of the west landing, where a player backs off to
throw the dagger. `_split` had the same hole: it checks `_clear_at` for the double's spot (a line
up the middle of a body, which misses the gate by 7 px) and never checks the real one's at all.

This was found through the suite, not by looking for it: the fix above shifted the random stream,
`_split`'s coin landed the other way, and `test_every_guardian_tell_is_heard_as_it_starts` lost
the Likeness's Blade tells because the real shadow was wedged in the seal for the whole 25 s
fight. It is older than this pass and older than the new movement; it goes back to pass 75.

## The fix

**It takes the ground he stands on.** `rise_spot` (new) takes the furthest place it can from
`BEHIND` (30 px) in to `RISE_GAP` - the shadow's own width and a pixel either side, so the two are
never in each other - that has the hall's floor at the hero's own feet (`ground_under` within a
pixel of his y) and room there for a whole body, behind him before in front of him. All nine
spots now come up on the floor the hero is standing on: 30 px in the open and in the corner (in
front of him there, since behind him is the wall), and 16 px at the far end of a step only 32 px
wide, which is as far along it as the step allows. The blow is unchanged in every other way - the
same sink, the same 0.45 s raised blade, the same cut, the same 0.6 s spent afterwards.

**And it steps out of what the glass left it in.** `body_fits` (new) puts the shadow's own box,
inset a pixel so that standing on a floor is not an overlap, through a shape query against the
walls, the sealed doors and the gate - the whole body, where `_clear_at` only probed the line up
its middle. `step_out` (new) returns the place nearest a given one where a body fits, searched
2 px at a time out to 96 px and toward the middle of the hall first. `_break_free` steps out
before the shadow is given weight, and `_split` steps out both halves. In the corner the shadow
now lands 60 px west of where the mirror held it, on the east landing, on the frame the glass
breaks, and fights.

## Checks

`test_the_cut_from_behind_comes_up_on_the_ground_he_stands_on` (new) holds a scripted hero still
at six of the hall's edges - the west corner facing out, both ends of the west step, the west
landing's inner end, and the east end's mirror of the corner and the step - and checks the rise
lands on floor at his own feet, with room for a whole body, at least `RISE_GAP` off. Then,
cornered, it jumps the cut for nothing and cuts the spent shadow for nothing. Mutation check:
with `_rise_behind` put back as it was, all six edges fail and the cornered jump costs 20.

`test_the_shadow_steps_out_of_the_glass_in_the_west_corner` and
`test_the_shadow_steps_out_of_the_glass_against_the_crown_gate` (new) stand the hero where the
mirror holds his shadow in the gate (which they check first), break the glass, and require it to
reach `stalk` standing where a body fits - then take it below a fifth and require both halves to
land and fight. Mutation check: with `_break_free`'s step out removed, the corner one fails with
the shadow still in `shatter` at x 929 after 4 s; the gate one still passes, so the corner is the
case that proves it.

`test_the_cut_from_behind_is_jumped_and_its_opening_is_free` (pass 715) passes unchanged: in the
open the rise is still exactly `BEHIND` px behind him.

## Also

- `fights/likeness-rise-tell.png` is a new workbench fight frame, 18 frames into the rise with
  the hero held still at the west landing's inner end: where the shadow used to come up in the
  air over the step, it now comes up on the landing he is standing on. (The corner itself cannot
  be captured: the arena does not start the fight within 64 px of a door.) Its crop is 360x200,
  not the 640x330 the other Crown Gate frame uses, because that box in this short room clamps
  both actors into the bottom fifth - the defect pass 733 left open for `likeness-heavy-tell.png`
  and `vorrund-leap-tell.png`, which are untouched here.
- `docs/art/guardian-briefs.json` carries the new rule in phase 1 and in the cut from behind's
  tell and counter.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged outside the gate hall. |
| World and level design | 15 | 99 | Unchanged. No tile moved: the hall's headroom and its steps were already right; what was wrong was where the fight put a body on them. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer and three guardian bases wait on his OK. The shadow is still the old hooded sheet. |
| Bosses | 10 | 99 | A blow answered by the floor it rises on now rises on that floor at every edge of the hall; and a fight that could be stopped dead by standing in a corner cannot be. |
| Systems | 10 | 99 | `body_fits` and `step_out` are the general question - where can a whole body stand here - that any guardian placed by something other than walking can ask. |
| Audio | 5 | 99 | Unchanged: the swell still marks the rise. |
| Stability and performance | 5 | 99 | A hang that ended the fight for good is gone. The searches are shape queries run once, on a rise, a shatter or a split, and stop at the first spot that fits. |
| Story and world | 5 | 99 | Unchanged, and truer: the glass gives your shadow the stone you are standing on, not the inside of a wall. |

Weighted: 98.8.

## Next

The standing guardian item's third round goes on with **the Drowned Warden** (`-- --practice=10`):
play it on the new movement, fix what the jump and the one-wall rule break in the Wellspring,
sharpen one attack's tell or pattern, and ask this round's two questions of it. Open for the
Warden from pass 734: from the water only the dive answers the wave, and its art waits on Sean's
OK of the base. Open for the Likeness after this pass: the shadow is still drawn from the old
hooded sheet and no longer matches the PixelLab hero it copies (a base redraw, held by the limit
of three bases waiting), and the Arcana shadow still backs off a landing's edge and climbs again
in the one case pass 733 left - walking toward the hero, which is unchecked by design.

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
