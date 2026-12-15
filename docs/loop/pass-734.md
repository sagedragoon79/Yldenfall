# Pass 734: the Warden's wave is aimed and marked, and not raised at a hero it cannot reach

Date: 2026-12-15. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on in the
rush's order to the Drowned Warden (`-- --practice=10`), whose first round (pass 716) left open
that a hero on the plank is answered only by the thrust and the geyser, that a jump out of the
water clears the wave at one timing in six, and that there is no fight frame of it on the
workbench. No PixelLab generations or Autosprite credits were spent: its art still waits on
Sean's OK of the base (art pass 11), and nothing here touches the sprite.

## Audit

A scripted hero with the Wellspring's kit played the sealed arena in all three phases, from the
back of both ledges, from a step, from the west island, from the plank and afloat in the pool.

- **Nothing on the water said which way the wave would come, or what it would climb.** The run
  was chosen as the water moved (`_raise_wave` read the hero's side at the end of the tell), so
  for the whole 0.7 s tell the only sign was the Warden's own raised arms — the same arms that
  raise for the slam. Which of his stones the wave would wash over he could learn only by being
  hit on it. Every guardian from pass 726 on marks what its blow reaches from the tell's first
  frame; this one marked nothing at all.
- **A third of phase 1 was spent on a wave that ran under the plank.** Pinned on the plank,
  64 px over the pool, the hero was reached by the wade's touch, the thrust in every phase, the
  geyser from phase 2 and the undertow and slam in phase 3 — so the plank is not a dead
  surface. But the wave never came near it: `TidalWave._ground` climbs solid stone only, and
  under the plank's columns there is nothing but water, so its foot stayed 64 px below his feet
  every time. Phase 1 forces a wave every third move, and pass 716 had already taught the
  Warden not to stab at a hero the trident cannot reach; the wave had no such rule.
- **From the water a stroke up is not an answer to a wave, and the bible already said so.** A
  floating hero sits at y 369, 49 px under the surface, with only his head clear; a stroke
  peaks at y 261 but needs about 30 frames to get there, and the crest bites to y 280. Across
  nine lead timings none cleared it. The bible's answer from the water is the dive (6.8, begun
  as the arms go up), which held in every test; the jump's 0.27 to 0.6 s window is from stone.
  Recorded rather than changed: the wave's crest is meant to be a wall you go under when you
  are in the water, and the new mark is what tells you to start.
- Everything pass 716 fixed still holds: the wave over the steps and across both ledges, the
  thrust's set aim and drawn line, the geyser's step aside, the hang in a swimmer's reach, the
  undertow's run or jump away, and the openings costing nothing to touch.

## What changed

Design bible 8.10; `docs/art/guardian-briefs.json` (phase 1); `DrownedWarden`;
`workbench/capture/capture_all.py`.

- **The run is set as the arms go up** (`_measure_wave`, `wave_run`, `_wave_dir`, `_wave_from`,
  `_wave_to`). At the tell's first frame the Warden picks the way the hero lies and walks the
  surface a tile at a time, the way the wave itself reads it (`wave_top`, solid stone only, up
  to `TidalWave.CLIMB_MAX`), out to the stone it will break on or the room's own wall. It does
  not follow him after that: he can cross the pool mid-tell and the wave still runs the way it
  was marked, as Thane Vorrund's leap and the Likeness's heavy do.
- **And it lies on the water** (`_draw_marks`, on a `MARK_LAYER` node over the water and the
  islands). A line of the spring's light runs from the Warden's feet to the break, stepping up
  onto each island, step and ledge it will climb, each stretch on a dark bed so the bright
  water does not swallow it, with a post standing where it breaks and beads running out along
  it from the raised arms. It brightens into the blow and is gone the frame the water moves.
- **The run is read off the room once, when it is set** (`_wave_pts`). The first draw
  walked the surface and asked the room for the ground at every sample, twice a frame
  (once for the bar, once for the beads) for the whole 0.7 s tell: `test_soak`'s boss
  frame budget caught it, the Wellspring's 99th-percentile frame at 17.15 ms against a
  16.6 ms cap. `_measure_wave` now keeps the sampled feet and the mark draws from them,
  which asks the room nothing while the tell is up; the arena came back to 4.25/14.51 ms.
- **It raises none at a hero the wave cannot climb to** (`wave_reaches`). On the plank, over
  water the wave cannot climb at all there, it stabs instead — which does reach him — or in
  phase 2 and later goes under for the geyser, which bursts up through the spot he stands over.
  A hero in the air is still reachable: the wave is running when he comes down.
- Looked at in a fight frame at 1x and 2x: the line lying along the pool past the hero, the
  two risers up onto the step and the entry ledge, the post at the west wall, the beads
  running out ahead of the water. It took three drawings. The first made the bar near-white
  and pulsed the whole of it, and at 2x it read as more of the limestone edging the ledges
  already wear. The second took that back to the spring's cyan at half light, which went too
  far the other way: in the captured frame the bar could not be made out at 1x at all, and at
  2x it was a row of ticks at the waterline that read as a railing. The bar now keeps the cyan
  but is laid on at full value, 3 px deep in a black bed; and each stretch is a tread at its
  own height with a 3 px riser joining it to the next, because a block as wide as the stretch
  and as tall as the climb drew a slab of cyan standing in the pool. The workbench has its
  first fight frame of the Warden, `fights/warden-wave-tell.png`: 0.4 s into the tell, with
  the hero dropping to the pool west of it.

## Tests

Two new tests in `tests/test_warden_arena.gd`.

- `test_the_waves_run_is_set_and_marked_from_its_tell`: nothing marked while it wades; on the
  tell's first frame the run is set, goes the way the hero lies, starts at the Warden's feet,
  and its line lies on the island, the step and the ledge at their own heights (and on the water
  under the plank, which it does not climb); it runs out past him to the west wall; crossing to
  the east mid-tell does not turn it; the mark is gone the frame the water moves, and the wave
  runs the way it was marked.
- `test_it_raises_no_wave_at_a_hero_it_cannot_climb_to`: he stands on the plank, the wave does
  not reach him there, and in 20 s of phase 1 it raises none, stabbing at him instead; from
  the island and afloat in the pool it reaches as before.

Pass 716's six tests still hold unchanged.

The frame budget: the Wellspring is the heaviest arena in the game before any of this
(a 60x45 room of water), and its 99th-percentile frame swings run to run; its average is
unmoved by the mark (4.25 to 4.46 ms across three runs, the same as the 4.27 ms the pass
began with). The Haar Spring's 24.07 ms in the first full run was this machine: a second
Godot, the capture that took the fight frame, had the GPU for part of it. Alone it reads
2.45/3.84 ms.

Mutation checks: with `wave_reaches` always true the plank test fails on both the reach
and on 20 s of phase 1 (the Warden raises its wave again, `wave_tell` back in the states it
went through). With the run recomputed at the blow instead of held from the tell, the mark
test fails on the wave running the way it was marked. With `_wave_to` left at the run's
start, it fails on the run reaching out past the hero to the west wall (446 instead of the
wall).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged; the Warden's sprite still waits on Sean's OK of its base. |
| Bosses | 10 | 99 | The wave's run is read off the water before it comes, and it is no longer raised at a hero it runs under. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round goes on in the rush's order: the Everbloom's avatar (`-- --practice=11`),
whose first round left open that its code drawing is far below its hall, that a jump straight
up over the lunge comes down on it, and that there is no fight frame of it on the workbench
(the tell frame crops the hero out). Ask of every attack: is it aimed at the hero; of every
landing, is it marked where he stands from the first frame; and of every arena, is there a
surface a hero can stand on where nothing in a phase reaches him. Also still open, and worth
one small pass: `fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png` frame both
actors in the bottom fifth of a crop clamped to a tall room's top, so the capture scene needs a
way to sit the crop on the ground the actors stand on. The marsh road's rain and fog overlay is
still the grade's first art defect, and old Hearthroot the first of pass 725's.
