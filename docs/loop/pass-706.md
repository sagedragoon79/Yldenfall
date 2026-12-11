# Pass 706: the Kettleforge Stair is a spike pogo again

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10, after PR 795 made lab A
the game's movement): "walk every zone on the new feel and fix what it breaks: jumps that only the
old 72 px arc or a one-wall climb made, pogo and pod routes, and boss arenas whose dodges were timed
to the old jump." Pass 705 did the Stillstone climbs. This pass walks the pogo and pod routes. The
boss arenas stay at the top of the queue. No PixelLab generations or Autosprite credits were spent.

## Audit

A scripted hero played every bounce-pod landing and every run of spikes or thorn bulbs the reach
checker pogoes, in its real room with the real controller, both ways, striking on time and two
frames late.

- **Pods (twelve on routes, all in the High Boughs):** a pod throws the feet 169 px over its floor,
  ten and a half tiles. Every landing the checker gives a pod (seven rows up at most) is made. Two
  landings are planks under a low ceiling (Leaf Landing, Sunlit Bough): the hero has to steer from
  the launch, which a player does.
- **Spike and thorn runs (twenty):** nineteen cross both ways. Most have planks over them, so the
  pogo is a second line; Polesend, the Old Flue, the Rail Gallery and the thorn pits are pogo proper.
- **The Kettleforge Stair did not cross.** It is the Delver's Pick's first lesson: 26 spikes for a
  floor, and a sign that says "Strike down as you fall, and the iron throws you up again." Four
  thorn bulbs hung five and six rows over the spikes (82 and 98 px over the floor). A pogo off the
  spikes carries the feet 91 px over the floor with Jump let go and 130 px held, and the head 54 px
  over the feet, so the first bounce put the hero's head in a bulb whichever way he went. A 54 px
  body fits under the lower bulbs only within 28 px of the floor: no bounce passes. The one way over
  was the chain of four 12 px bulbs, which the bot made on time and two frames late and missed four
  frames late, with spikes under every miss. The reach checker passed the room: it gives a pogo a
  flat hop and does not know how high a bounce carries the head.
- **The Ring of Thorns** (off the map): its spike trench, its chain of five bulbs and its two steps
  to the bell are all made, two frames late too. Its bulbs stand over a trench, with footing at
  both ends level with them, which is why its chain works and the stair's did not.

## What changed

Design bible 6.16; `levels/README.md`; one room.

- **Kettleforge Stair:** the four thorn bulbs are gone. The stair is a plain spike corridor, as its
  sign teaches: two or three bounces across, either way, with Jump held or let go.
- **The rule:** nothing that hurts hangs within eleven rows over a spike a route pogoes (the trials
  are their own courses). A thorn-bulb chain stands over a pit or open air, not over a spike
  corridor.
- No number changed: the pogo, the pod and the jump are as PR 795 left them.

## Tests

New `tests/test_pogo_routes.gd` (255 checks with the pod tests already there):

- `test_every_bounce_pod_throws_the_hero_to_its_landing` rides all twelve pods to their landings,
  and `test_every_pod_on_the_map_is_played` fails when a room gains a pod that is not in the list.
- `test_every_spike_and_thorn_run_is_crossed_both_ways` crosses all twenty runs east and west, on
  time and two frames late, unhurt.
- `test_the_kettleforge_stair_is_a_spike_pogo` crosses the stair with Jump let go as well.
- `test_nothing_hangs_in_a_spike_pogos_way` reads every room on the map for a bulb within eleven
  rows over a spike.
- `test_the_ring_of_thorns_is_pogoed_end_to_end` plays the ring's three legs.

Mutation check: with the four bulbs put back, three tests fail (9 checks): the crossing both ways,
the stair with Jump let go, and the rule.

Full suite on this PC: run alongside CI for this pull request; its count, and any timing budget
missed on a busy PC, are in the pull request's description and on the workbench.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Lab A is the game's movement (PR 795); Sean's by-hand check is under way. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Pods and pogo runs are walked; the Pick's first lesson is open again. The arenas are not walked yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | Dodges timed to the old jump are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

The last part of Sean's first item, which is also his second: one guardian a pass in boss practice
(`-- --practice=N`), starting with the Haar Wyrm: its arena on the new jump and one-wall rule, one
attack's tell, its art against the style guide. The independent grade is due at pass 710, or sooner
with a pass that changes more of the picture than four bulbs.
