# Pass 741: the corner where no answer was

Date: 2026-12-16. No new notes from Sean (the four in `workbench/notes.json` are all answered or
waiting on him). His standing item of 2026-12-10 is still the queue's first and this pass takes
its next turn: the Haar Wyrm, for the third round. Guardian art is blocked at the limit of three
bases waiting on his OK, so this is mechanics and readability. No PixelLab generations or
Autosprite credits were spent.

This pass was started by an earlier run that an app restart cut off; it was resumed from the
working tree it left, and the one thing it had not finished is the arena fix below.

## Audit

Pass 725 made the geyser answerable: it is aimed at the ground at the hero's feet and ends where
it strikes, so a step **away from the head** leaves the line. That pass's own note said what it
left open — "backed against the west wall only a climb answers the geyser". Played again on the
new movement, that is worse than it read:

| Where | Step away | Jump | Down + Jump | Wall climb |
| --- | --- | --- | --- | --- |
| Open floor, 120–840 px | leaves it | — | — | — |
| Back to the west wall | no floor to step onto | struck | no floor under him | leaves it |
| The east corner | no floor to step onto | struck | no floor under him | **nothing** |

The answer the fight is built on needs ground on the far side of the hero, and in a corner there
is none. In the east corner there was no answer at all: the arena's east wall has no climbable
face a hero pressed into it can take, and the jet holds 1.4 s — longer than any jump.

A second thing came out of measuring it. The east door stands four tiles over the arena floor,
reached by a one-way step, and the one tile of floor inside the doorway was an open alcove under
that step. Out of the fight a hero there jumps through the step and has the room's full height.
Sealed for the fight, the arena's roots fill that tile from the doorway down to 64 px over the
floor: a hero standing in the alcove had **10 px of headroom** and no jump at all, against
anything the fight does. The geyser filled that pocket.

## What changed

Design bible 8.4; `scripts/bosses/haar_wyrm.gd`, `scripts/bosses/hydra_geyser.gd`,
`levels/haar/spring_of_haar.room`, `docs/art/guardian-briefs.json`, `tests/test_wyrm_arena.gd`.

- **The line is never aimed into the last stride of floor at either wall**
  (`HaarWyrm.GEYSER_WALL_CLEAR`, 72 px). `geyser_mark` clamps the aim inside the arena, so the
  strike always stands a stride in from the wall and a cornered hero is behind it, not under it.
- **Where it lands, boiling water sheets along the ground downstream** (`HydraGeyser.wash_of`,
  `wash_rect`): a front 14 px tall running 64 px at 800 px/s, for 10 unparryable. It is a front
  that runs out, not a pool that lies there — it passes any one place in a few hundredths and is
  gone in 0.08 s — so the 68.6 px jump clears it and comes down after it has passed. The jump is
  timed to the jet landing, not held. That is the corner's answer, and standing still is still
  struck, so the corner is not a safe place either.
- **The wash is marked from the first frame the line locks** (`HaarWyrm.geyser_wash`), as long
  and as tall as the sheet: a bar of the water's blue along the floor downstream of the strike,
  with a post where it ends and beads running out along it, over the room's fog like the rest of
  his tells. This follows pass 726's rule for every mark on the ground — as wide as what lands,
  from the first frame — and it means a cornered hero is told to jump before the jet is in the
  air.
- **The stone under the sealed east door is solid from the floor to the step.** The alcove is
  gone; the one-way step into the doorway now rests on it, so the walk to the door is unchanged
  and there is nowhere on the arena floor a hero's jump is taken from him.

## Tests

`tests/test_wyrm_arena.gd`, all played by the scripted hero with the real controller in the real
arena:

- `test_the_geyser_is_answered_in_both_corners_by_a_jump` — cornered at either wall, a jump
  pressed 18, 27 or 36 frames after the lock leaves it; standing still is struck, and so is
  walking into the line. Mutation: `GEYSER_WALL_CLEAR` back to 0 fails it.
- `test_the_geysers_tell_marks_the_wash_it_will_leave` — the mark is there from the lock, as tall
  as the sheet, lying on the ground it will run over, running downstream of the strike and over
  the hero, with the strike itself a stride in from the wall; and the jet then washes where the
  mark said. Mutation: `WASH_REACH` to 0 fails it on three checks.
- `test_no_standing_place_on_the_arena_floor_robs_him_of_his_jump` — walks the whole arena floor
  in 8 px steps and jumps at each standing place, failing any that gives under 40 px. Before the
  room fix it failed with `["928 (10 px)", "936 (10 px)"]`.
- `test_a_step_back_from_the_head_leaves_the_geysers_line` now samples the open floor only
  (120–840 px); the corners are the new test's business.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | One place on a boss arena's floor took the hero's jump away; the arena floor is now tested end to end for it. |
| Art cohesion | 15 | 98 | Unchanged — the backdrops still wait on Sean's palette answer and three guardian bases wait on his OK. |
| Bosses | 10 | 99 | The geyser had a corner with no answer at all, and the hero can now play his way out of both; the wash it leaves is marked from the lock like every other ground mark since pass 726. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. The wash has no sound of its own yet; it rides the geyser's rush. |
| Stability and performance | 5 | 99 | Unchanged — one more rect pass per firing jet, on one guardian. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.8.

## Next

**Waiting on Sean**, unchanged from pass 740: whether the master palette grows a 13th ramp of
cool neutrals (96 → 104), so the far and ridge backdrop layers can be posterized as the grade
asks. `shots/haar-far-posterized.png` is the evidence, and until it is answered the grade's
second defect cannot be closed.

The standing guardian item's third round continues: **Gnarlmaw** (`-- --practice=2`) is next, and
its open notes from pass 726 are the hanging tail passing through the high ledge and a cornered
hero having one way out of a plunge that the mark does not say. The ask this round, from this
pass: **is there a place in the arena where the answer the fight is built on has no room to be
played — a corner, a wall, a ledge's end — and does anything there answer it instead.**

Otherwise the pass 738 grade's list in its order: pixel density (Skyrend and Snapcrown drawn at
two to three times the hero's feature size, and the fight frames saved at 800 x 480 beside
1920 x 1080 room pictures); the hero's silhouette; the three-band value policy; the corridor
layouts; the tilesets' corners; the shared outline and face rule; the lighting's direction; the
hue monotony; the shop's icons; and the foreground occlusion layer. One small mechanical item is
still open from pass 733: `fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png`
frame both actors in the bottom fifth of a crop clamped to a tall room's top.
