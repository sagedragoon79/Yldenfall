# Pass 708: Gnarlmaw comes back the way he went

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes Gnarlmaw, the first guardian
of the rush. No PixelLab generations or Autosprite credits were spent: his sheet is unchanged.

## Audit

A scripted hero with the Climbing Glove and nothing else (what the critical path gives by the Root
Chamber) played, with the real controller in the real room, each thing the fight asks of a jump.

- **The ledges:** the low ledge stands 96 px over the floor and the high one 80 px over the low,
  against a 68.6 px jump. Each is a jump to the wall and a wall jump back over the ledge, with the
  second press anywhere from 0 to 8 frames after the touch; the slowest lands in about a second.
  One wall jump a climb, so the one-wall rule costs nothing here. Without the Glove the low ledge
  is not reached. Held.
- **A passing lunge** (0.9 s of cracks, then 360 px/s from the far wall): from ten columns across
  the floor the hero runs to the nearer wall and climbs over it unhurt. Held.
- **The dangling tail** hangs with its tip 160 px over the floor: an upward cut pressed 8 to 18
  frames into a jump reaches it, and the hero comes down unhurt. Held.
- **The stuck tail did not hold, and never had.** The bible says the bite leaves "his tail near
  the wall he came from" and the brief says "run to the wall he came from and strike the amber
  tail sacs". But every lunge came from the wall far from the hero, so the tail lay across the
  room with 550 px of plated body on the floor between. A hero who ran for it from his ledge lost
  two masks and landed one cut on a plate (2 damage); the body is 44 px tall and a jump from a
  ledge crosses 110 px of a 416 px gap. Every test that struck the stuck tail had set the hero
  beside it. The 48 poise of the stagger (six cuts in the 2.6 s window) could not be built at all.
  This is older than the new movement: the old 72 px jump crossed no more of it.
- **Phase 3 had the same hole over a pit.** Every lunge bites and every one came from the far
  wall, so no tail was ever on the hero's side: the last 180 HP could only be chipped off plates.

## What changed

Design bible 8.1; `docs/art/guardian-briefs.json`; `Gnarlmaw`.

- **The bite comes back out of the wall he went into** (`Gnarlmaw._lair`). In phase 1 the first
  lunge of each pair still comes from the far wall and passes into the wall beside the hero's
  ledge. The second bursts back out of that wall under his feet, bites into the far one, and its
  tail comes to rest by the hero. A lunge out of the ceiling's phase, with no such wall, takes the
  far one as before.
- **Where the tail rests.** Over the floor the tip stops 184 px from the wall he came out of
  (`TAIL_REST_FLOOR`): 72 px of clear floor past the ledge's end, so a hero who steps off the
  ledge lands beside the sacs and not on them (at 136 px he drifted into them and lost a mask).
  Over the pit it stops at 136 px (`TAIL_REST`), a body's width past the end of the ledge or stub
  on its lane, where a blade reaches it. The head chews on into the far wall to make the room; the
  crash still comes when it meets the wall.
- **Phase 3 alternates walls.** Each lunge comes out of the wall the last went into, the first
  from the far wall. Every second lunge leaves its tail on the hero's side, and over six lunges
  each of the three lanes gives one opening.
- A bite out of the wall beside a hero who stands on the floor leaves time to climb: started at
  once, or 20 frames into the 0.9 s of cracks, he is over it. Standing still, he is hit.
- Looked at in the room at the second lunge's burst and at the bite: the three amber sacs lie just
  past the hung ledge with clear floor between them and the wall. Seen in the same pictures and
  not new: a body coming out of the west wall shows through the west door's opening.

## Tests

New `tests/test_gnarlmaw_arena.gd` (six tests, 142 checks):

- `test_the_ledges_are_climbed_off_their_walls` climbs both steps on both walls at five timings,
  and not at all without the Glove.
- `test_a_floor_lunge_is_dodged_from_anywhere_on_the_floor` runs and climbs from ten columns.
- `test_the_biting_lunge_comes_back_out_of_the_wall_he_went_into` plays phase 1 on each side: the
  first lunge dodged, the bite out of the hero's wall, the tail at `TAIL_REST_FLOOR`, a step off
  the ledge onto clear floor, and cuts that stagger him in the one window with the hero unhurt.
- `test_a_burst_from_the_wall_beside_him_leaves_time_to_climb`.
- `test_phase_three_leaves_every_second_tail_on_the_heros_side` plays six lunges from the west
  ledges: the walls alternate, each is dodged by Down and Jump or a climb, and each near tail is
  cut from the ledge or stub on its lane.
- `test_the_dangling_tail_is_cut_from_the_floor`.

Mutation check: with the bite taken from the far wall again, the third test fails eight checks on
each side (24 and 20 dealt where 48 are asked, three masks lost) and the fifth fails five (the
walls never alternate, no lane gives a tail).

Full suite on this PC: run alongside CI for this pull request; its count is in the pull request's
description and on the workbench.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Root Chamber is walked on the new jump. Eleven arenas are not yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | Gnarlmaw's weak point can be reached by playing, in phases 1 and 3. Eleven guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

The Foreman in boss practice (`-- --practice=2`), then Durgan and Gloamweaver, one a pass. Ask of
each what this pass found: can the hero reach the opening by playing, not by being set beside it.
A body in the west wall shows through the Root Chamber's west door. The independent grade is due
at pass 710.
