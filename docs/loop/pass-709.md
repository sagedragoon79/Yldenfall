# Pass 709: the slumped Foreman does not hurt to touch

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes the Foreman, the second
guardian of the rush. No PixelLab generations or Autosprite credits were spent: his sheet is
unchanged.

## Audit

A scripted hero with the Climbing Glove and nothing else (what the critical path gives by the
hall) played, with the real controller in the real arena with its door sealed, each thing the
fight asks of him. The first probes ran without the arena and the golem charged out through the
open west door; every number here is from the sealed hall.

- **The ledges** stand 64 px over the floor against a 68.6 px jump: one jump straight up from
  anywhere beneath a ledge, or a running jump from either side, 34 frames either way. From beside
  a ledge a jump straight up misses. No wall is needed, so the one-wall rule costs nothing. Held.
- **The charge** (250 px/s, 300 below half) is jumped where the hero stands with the press
  anywhere from 70 to 150 px of closing gap in both phases; running at it the window is 90 to
  160 px, running from it 40 to 160. On a ledge it passes 18 px under his feet. Held.
- **The pound:** a hero beside the golem who walks away 0.2 s into the tell is clear of the fists
  and outruns the wave (165 px/s against 170 px/s for 0.9 s). Standing 120 px off, a hop clears
  the wave and standing still is struck for 12. Held.
- **The boulder** lands on a hero who stands and misses one who walks on. Held.
- **The opening did not hold.** The golem slumps against the wall it ran into, and the ledges end
  64 px from the walls: he lies in that gap. The nearest way down to him from the ledge the fight
  sends you to, a step off its end, came down on him and cost 20, in 24 tries of 24 (three places
  on each ledge, the stick let go at the edge, 4 or 8 frames later, or held). A drop through the
  ledge (Down + Jump) reached him unhurt and landed five or six cuts. So the opening could be
  reached by playing, but the obvious way to it punished the player who had read the charge.
  This is older than the new movement.
- **From the floor it is a matter of where he stood:** jumping the charge 150 px off the wall
  leaves five cuts, mid-hall two or three, the far half none (the stun is 1.8 s, he runs
  165 px/s). That is the fight's lesson, bait him with a wall at your back, and it stays.
- **The art, in the lineup tool at 2x:** the sheet reads well and the slumped pose (turned to the
  wall, lamp dark) says "open". Two things for an art pass: the pound's tell draws him a third
  narrower than his idle, and his sprite stands about 67 px tall over a 46 px body, so his helm
  and pick pass through a hero who jumps him cleanly and through the ledge he runs under. A
  redrawn sheet needs a base Sean approves first, and three bases already wait, the limit.

## What changed

Design bible 7 (the Rock Golem) and 8 (the openings table); `docs/art/guardian-briefs.json`;
`Foreman`.

- **Slumped, the golem does not hurt to touch** (`Foreman._slumped`, `Foreman.CONTACT`). From the
  crash until he is back on his feet, the 1.8 s of the stun and the 0.7 s he takes to rise, his
  rock deals no contact damage; walking again, it deals 20 as before. The rise is the time to
  step back. A charge, a pound, a throw and their recoveries are unchanged.
- The crash's rocks still fall, one over where the hero stood: that pressure on the opening stays.

## Tests

New `tests/test_foreman_arena.gd` (five tests, 56 checks):

- `test_a_ledge_is_one_jump_from_the_floor`: both ledges, five places beneath each, three running
  jumps, and the miss from beside.
- `test_a_charge_is_jumped_or_stood_over`: both phases, five timings, two places on the ledge,
  and standing still he is run down.
- `test_the_slumped_golem_is_cut_from_the_ledge_beside_it`: both phases, both walls, two places:
  the drop through and five cuts or more, losing no more than one rock; and from the floor.
- `test_a_slumped_golem_does_not_hurt_to_touch`: nine steps off each ledge's end cost nothing,
  the cuts land in full, rising he is still harmless, and on his feet he hurts again.
- `test_the_pound_is_walked_out_of_and_its_wave_hopped`: both phases, with the boulder.

Mutation check: with the slump taken out, the fourth test fails four checks (0 of 9 steps unhurt
at each wall, the stun costs him, rising hurts).

Full suite on this PC: run alongside CI for this pull request; its count is in the pull request's
description and on the workbench.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Foreman's Hall is walked on the new jump. Ten arenas are not yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | The Foreman's opening no longer punishes the step that reaches it. Ten guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

Pass 710 is the independent grade. Then Durgan in boss practice (`-- --practice=3`) and
Gloamweaver, one a pass, asking the same of each: can the hero reach the opening by playing, and
does the obvious way to it cost him. For an art pass: the Foreman's narrow pound tell and his
sprite's height over his body. A body in the west wall still shows through the Root Chamber's
west door.
