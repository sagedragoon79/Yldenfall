# Pass 714: Thane Vorrund's stair reaches his crown, and thrown he lies where he lands

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes Thane Vorrund, the eighth
guardian of the rush. No PixelLab generations or Autosprite credits were spent: the king is
drawn in code, and his PixelLab base still waits on Sean's OK.

## Audit

A scripted hero with the Climbing Glove, the Rune Dagger, the Delver's Pick, the Featherstep
Boots, the Deluge, the Elven Stride, Emberfall, the Tempest Lance, Wisplight, the Seer's Lens and
the Stillstone (what the critical path gives by the throne) played, with the real controller in
the real sealed hall, each thing the fight asks of him. He is not perfect: he gives away 0.2 s
after turning the glass and 0.1 s on every landing, as the Stillstone climbs of pass 705 do.

- **The leap held.** A step away as he leaps, then a jump over the wave, costs nothing whenever
  the step begins (0.33 to 1.0 s into the leap). A stride in under him works too. Standing still
  is struck, and so is a jump in place: the axe comes down where the hero stood.
- **The cracked king's spikes held.** A jump begun 0.30 to 0.47 s after the axe rises clears the
  line 30 or 60 px from him; at the line's far end (110 px) the jump comes 0.1 s later. A jump
  begun with the tell is too early.
- **The stair did not reach his crown.** This one the new jump broke. The stair was four shards
  and then 120 px of dais to where he stood, at its centre. Lab A's jump floats: one turn of the
  glass (2.5 s) carries four footholds and no more (pass 705), and the crown was a fifth. A
  climb with no fault in it stood on the top shard as time ran again. Until this pass the climb
  had never been played: the tests set the hero on a held shard and called the crown blow.
- **Thrown, he could not be reached.** Older than the new jump. He was thrown at 260 px/s and
  slid on at that speed for the whole 1.8 s he lay open: 470 px down the hall, faster than a
  run. A hero who dropped off the dais and ran for him landed no cut, at any distance. The
  opening the whole phase is played for gave nothing.
- **The open king cost 16 to touch.** Reeling from a parry, a hero who ran right in to him lost
  a touch and landed one cut of three (as with the Foreman, Durgan, Gloamweaver, Snapcrown and
  Skyrend).
- **Brushing the ward costs 16.** A leap from the top shard that goes sideways before it has
  risen over his crown runs into him. That is the fight's risk, and it stays.

## What changed

Design bible 8 (the openings table) and 8.7; `docs/art/guardian-briefs.json`; `ThaneVorrund`.

- **Three shards, and he stands at the dais's front** (`SHARDS` 3, four before; `THRONE_STAND`
  24 px in from the dais's face, `seat()`; the dais's centre before). The top shard rises 24 px
  before the dais and he stands 24 px onto it, so his crown is one 48 px step past the top shard:
  the stair's fourth foothold. With the Boots, the glass turned anywhere from 0.67 to 1.77 s
  after his crown blazes ends with a blow on it. On single jumps alone the turn must come as the
  last shard clears the floor (1.07 to 1.27 s). A leap made before time runs again still lands.
- **Thrown, he lies where he lands** (`THROWN` 175 px/s, 260 before; `_lain`): 110 px out, at
  the foot of the dais, and the 1.8 s is counted from when he lands. A hero who drops off the
  crown lands five or six cuts.
- **Reeling or fallen, he costs nothing to touch** (`ThaneVorrund.harmless_to_touch`,
  `CONTACT`). On his feet again he costs 16.

Pictures looked at: the held stair with the hero on its middle shard and the king warded at the
dais's front, and the king fallen at the dais's foot with the hero beside him, at 1x in the
room's camera. The stair reads as leading to his crown. Fallen, he still stands upright with the
axe dropped: he has no pose of his own for it (see Next).

## Tests

New `tests/test_vorrund_arena.gd` (five tests).

- `test_one_turn_of_the_glass_carries_him_up_the_shards_and_onto_the_crown`: ten turns of the
  glass 0.67 to 1.77 s after the blaze with the Boots, three on single jumps, the stair's count
  and the seat's place.
- `test_thrown_he_lies_at_the_foot_of_the_dais_and_costs_nothing_to_touch`: a real climb and
  crown blow, then run in to 50, 30 and 6 px and cut until he rises.
- `test_the_reeling_king_costs_nothing_to_touch`: the same three distances after a parry.
- `test_the_leap_is_stepped_out_from_under_and_its_wave_jumped`: four timings, and standing still.
- `test_the_cracked_kings_spikes_are_jumped`: three distances, three timings each, and standing
  in the line.

`test_thane_vorrunds_shards_are_a_stair_while_time_stands_still` now reads three shards.

Mutation checks: with four shards and the centre seat, none of thirteen climbs reaches the crown
(17 checks fail); with the old throw and slide he lies 448 px from the dais and no cut lands
(6 fail); with the open king's touch charged, the fallen king's six cuts cost 96 and the reeling
king's cost 32 for one cut (3 fail).

Full suite on this PC: 44,074 checks passed and 5 failed, all five wall-clock budgets (room load under
500 ms, a settled frame under 8 ms, the Spires' rain). Another program was running a game on the PC, the
rooms named change from run to run, and unchanged main fails the same two budgets in the same hour
(`evercrown/proving_scar` 654 ms, `spires/sky_steps` 8.71 ms). This pass changes no room and nothing
that loads. CI's run is the one that counts for them (as in pass 705).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Hall of Still Water is walked on the new jump. Five arenas are not yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | Thane Vorrund's stair can be climbed to his crown by playing, the fall it earns can be reached and cut, and his openings cost nothing to stay in. Five guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

Pass 715 is the independent grade (every fifth pass), with the Likeness in boss practice
(`-- --practice=9`) as its guardian, then the rest of the rush's order, one a pass, asking the
same of each. For Thane Vorrund, later: fallen and reeling share one pose that still stands
upright (a pose on his back or on one knee, with his art pass once Sean has passed the base);
nothing in the shards' tell says when to turn the glass (the last shard clearing the floor is
the moment, and it has no mark of its own); a jump in place is no answer to the leap, which
its tell does not say; a hero who waits far from the stair cannot reach it inside one turn,
and the king calls the shards in the same place each time, so that is learned once; and the
Shade Knight was kept out of these climbs, so the climb with a guard on the floor is not
played. For Skyrend: a streak along the stoop. For Snapcrown: a thicker vine. For Gloamweaver:
the high ledge, the faint floor shadow, a cut of her own for the ride. For Durgan: a phase 1
that asks a hero off a ledge. A body in the west wall still shows through the Root Chamber's
west door.
