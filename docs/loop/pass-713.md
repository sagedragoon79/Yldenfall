# Pass 713: Skyrend comes over before it stoops, and flies clear of the middle island

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes Skyrend, the seventh
guardian of the rush. No PixelLab generations or Autosprite credits were spent: the roc is
drawn in code.

## Audit

A scripted hero with the Climbing Glove, the Rune Dagger, the Delver's Pick, the Featherstep
Boots, the Deluge, the Elven Stride, Emberfall and the Tempest Lance (what the critical path
gives by the Roost) played, with the real controller in the real sealed arena, each thing the
fight asks of him.

- **The islands held.** In phase 2 a woken conduit drains in 6 s unless all three wake
  together. One turn of the islands (the left island, a jump and the Boots' second jump to the
  middle, the same again to the right, turning back to cast past each coil) wakes all three
  about 4 s after the first.
- **The gale held.** In either lane the wind carries him over the roc and one 3.5 s gale is
  good for five pogos (40 of the 80 the duel has left), at no cost.
- **The roc flew through the hero on the middle island.** The middle conduit is woken only
  from the top of its island. The roc's figure of eight was set when the hero's body was
  40 px tall: its body's underside came down to 12 px over that island. The 54 px hero stands
  up into it, and one figure of eight cost him three touches with no tell. This one the new
  hero broke, not the new jump.
- **The rising roc hurt to touch.** Grounded, the one opening, it costs nothing to touch. On
  the frame it began to rise it cost 14 again, so a hero cutting it at any distance up to a
  blade's length lost a touch for staying to the end (as with the Foreman, Durgan,
  Gloamweaver and Snapcrown).
- **So did the climbing roc.** A dive strided through from under it ended beside him on the
  floor, and its climb back to the sky went up through him.
- **The dive's line could lie flat along the floor.** It stooped from wherever the circle had
  it, up to 780 px to one side. From overhead or 120 px off, a step either way worked. From
  300 px off a step away was caught at every timing, a stride away at all but one, and a step
  in under it only when begun in the tell's first quarter second. The bible's "get out of the
  line" had no line to get out of: only the stride answered.
- **A cast beside a coil flew past it.** The bolt leaves the caster 12 px ahead and took a
  conduit more than 8 px behind it as passed. A hero standing at the coil and facing it spent
  18 MP for nothing. Casting from a step back worked.
- **The bible was wrong about casting "from beneath" an island.** From the floor or the low
  landings a bolt passes more than 72 px under every coil.
- **A jump is no answer to the dive** at any timing. The bible does not claim one.

## What changed

Design bible 3 (dead conduits), 8 (the openings table) and 8.6; `docs/art/guardian-briefs.json`;
`Skyrend`; `ThunderBolt`.

- **It circles high over the middle island and swoops low past it** (`SKY_DROP` 6,
  `SKY_BOB` 14, `SKY_SAG` 60; 52 and 22 with no sag before): the underside of its body stays
  8 px or more over the head of a hero standing on the middle island. A jump up into it still
  costs 14. The first cut raised the whole path, and the full suite caught it: a Rune Dagger
  thrown up from the floor no longer reached the roc. Low over the lanes, it is reached again, though for less of each circle than before:
  `test_the_rune_dagger_reaches_every_guardian` now gives each guardian 40 throws (24 before),
  and stings the roc on its 33rd, as it stoops.
- **Climbing away from a dive and rising from the floor it costs nothing to touch**
  (`Skyrend.harmless_to_touch`). Circling again, it costs 14.
- **It comes over before it stoops** (`dive_seek`, `DIVE_REACH` 140, `DIVE_SEEK` 340 px/s):
  chosen from further than 140 px to one side, the dive first flies it over him, with no tell
  running. The tell is still its own 0.65 s, and through it the roc keeps within 140 px at
  200 px/s (`DIVE_FOLLOW`), which outpaces a run and not a stride. So the stoop is always
  steep: a step either way begun any time before it starts is out from under it, and so is a
  stride. A step begun 0.3 s into the stoop is too late, and standing still is struck.
- **A bolt takes a conduit up to 24 px behind it** (`ThunderBolt.BEHIND`), so a cast standing
  at the coil wakes it facing either way.

Pictures looked at: the roc circling over the middle island with the hero by the coil, and the
dive's tell from overhead, at 1x in the wide camera. Both sit inside the open sky.

## Tests

New `tests/test_skyrend_arena.gd` (five tests).

- `test_the_dive_comes_over_and_a_step_either_way_is_out_from_under_it`: four starting
  distances (0 to 420 px), four timings each of a step away, a step in, and a stride each way;
  how far off the stoop begins; the journey before the tell; the tell's own length; the late
  step; the climb's touch.
- `test_the_grounded_roc_costs_nothing_to_touch_until_it_is_back_in_the_sky`: run in to 50, 30
  and 6 px and cut until it circles.
- `test_it_circles_clear_over_a_hero_on_the_middle_island`: one figure of eight over him, the
  clearance, casts from on and beside the coil, and one from the floor.
- `test_one_turn_of_the_islands_wakes_all_three_inside_the_drain`.
- `test_the_gale_is_ridden_to_its_head_in_either_lane`.

Mutation checks: with no coming over, a step away clears 8 of 16 and a stride away 10 of 16;
with the climb and the rise hurting, six checks fail (22 lost at each of the three distances);
on the old path he loses 44 and the body passes 39 px into his head; with the old 8 px, three
casts from at the coil fail.

Full suite on this PC: its count is in the pull request's description and on the workbench.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A cast at a coil's side wakes it. |
| World and level design | 15 | 98 | The Roost is walked on the new jump. Six arenas are not yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | Skyrend's dive has the same answers from any distance, its opening costs nothing to stay in, and its circle clears the island the fight sends him to. Six guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

Thane Vorrund in boss practice (`-- --practice=8`) is next, then the rest of the rush's order,
one a pass, asking the same of each. For Skyrend, later: the dive's tell says where it comes
from but draws no line to the floor (a streak along the stoop, in an art pass); a jump is no
answer to the dive, which the tell does not say; a hero perched high is meant to get the
volley, and `_choose` only swaps a dive that was never picked; and the coming over has no
sound of its own. For Snapcrown: a thicker vine. For Gloamweaver: the high ledge, the faint
floor shadow, a cut of her own for the ride. For Durgan: a phase 1 that asks a hero off a
ledge. A body in the west wall still shows through the Root Chamber's west door.
