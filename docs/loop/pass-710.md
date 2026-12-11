# Pass 710: the lift's ledges catch a wall jump, and the buried drill does not hurt to touch

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes Durgan, the third guardian of
the rush. No PixelLab generations or Autosprite credits were spent: his sheet is unchanged.

## Audit

A scripted hero with the Climbing Glove and the Delver's Pick (what the critical path gives by
the lift) played, with the real controller in the real arena with both doors sealed, each thing
the fight asks of him.

- **The ledges did not hold.** They stand 96 px over the floor against a 68.6 px jump, so each
  is climbed off the wall beside it. The new wall jump throws the hero well clear whatever he
  holds: at the ledge's height he comes down 57 to 96 px from the room's edge steering back at
  the wall, 126 to 129 px with the stick let go, and 155 to 200 px held toward the ledge. The
  ledges ran from 48 to 128 px. Held toward the ledge, the natural thing to hold, he flew over
  it every time; with the stick let go he landed on its last two pixels or just past them. Of
  24 climbs a side, 16 made it, all of them steering back or on the lip.
- **A kick in the jump's first frames falls short** (a wall jump rises 63 px, so the kick must
  come 33 px up the wall, about five frames into a jump begun beside it). A running jump at the
  wall touches it high enough that any kick makes it. That is the wall being climbed, and stays.
- **The charge** (270 px/s) is jumped where he stands with the press anywhere from 100 to
  165 px of closing gap in both phases, a quarter of a second; running at it the window is 100
  to 190 px, running from it 130 to 190. On a ledge it passes under him. Held.
- **The stomp:** a hero beside the hull who walks away 0.2 s into the tell is clear of the slam
  and stays ahead of its wave. Held.
- **The pogo:** a jump from 80 or 100 px off comes down on the stacks and bounces four times
  without touching the floor or the hull, 8 a strike. From 60 px off the jump clips the hull's
  side. Held.
- **The opening did not hold.** The drill buries itself with the hull 32 to 82 px from the
  room's edge, under the wall end of the ledge. A drop through the ledge anywhere over it came
  down on the hull and cost 20, seven places of seven. Stepping off the ledge's far end and
  walking back landed two to four cuts unhurt, and from the floor a hero who jumped the charge
  120 px from the wall lands six. So, as with the Foreman, the opening could be reached by
  playing, but the nearest way to it punished the player who had read the charge. This is
  older than the new movement.
- **The dive could end on a ledge.** The machine landed on whatever it met, and the ledges are
  floors to it: from the wall it climbed, a mark under the ledge beside that wall ended the dive
  on the ledge, with the drill buried 96 px over the hero's head. The longer ledges would have
  caught every dive at a mark in the west or east third of the lift.
- **Not fixed, for a later pass:** a hero who stands on a ledge is out of reach of everything
  but the falling rocks. The charge passes under, the stomp's wave runs along the floor, and the
  dive goes to the floor beneath him. The ledges are a rest, and the fight is still won from the
  hull's top, but a phase 1 with no rocks never asks him to come down.
- **The art, in the room's picture:** the longer ledges hang from the same chains and read as
  lift staging. His sheet was not changed; a redrawn sheet needs a base Sean approves first, and
  three bases already wait, the limit.

## What changed

Design bible 8 (the openings table) and 8.2; `docs/art/guardian-briefs.json`;
`levels/tower/kettleforge_lift.room`; `Durgan`.

- **Each ledge is ten tiles long** (160 px, columns 3 to 12 and 27 to 36), where it was five.
  A wall jump lands on it whatever he holds after the kick: 24 climbs of 24 a side.
- **Buried, the hull does not hurt to touch** (`Durgan._buried`, `Durgan.CONTACT`). From the
  moment the drill is driven into a wall or the floor until the machine walks again, the stuck
  time and the 0.6 s it takes to pull free, its hull deals no contact damage; walking, it
  deals 20 as before. A recovery that follows no burial (a stomp, a charge that ran out in the
  open) hurts as ever.
- **The dive passes through the ledges** and always ends on the floor at its mark.

## Tests

New `tests/test_durgan_arena.gd` (six tests, 65 checks):

- `test_a_ledge_is_climbed_off_its_wall_whatever_he_holds`: both ledges, standing and running,
  four kick timings each, three things held; a jump straight up and an early kick fall short.
- `test_the_charge_is_jumped_or_stood_over`: both phases, five timings, two places on the
  ledge, and standing still he is run through.
- `test_the_buried_drill_does_not_hurt_to_touch`: both walls, four drops through the ledge onto
  the hull, three cuts or more a drop; pulling free it is still harmless, walking it hurts.
- `test_the_buried_drill_is_cut_from_the_floor`: five cuts from 120 px, three from 200.
- `test_the_stomp_is_walked_out_of_and_the_hull_bounced_on`: both phases; four bounces.
- `test_the_dive_is_stepped_out_of_and_struck`: three reactions, a strike from above before it
  pulls free, three marks reached through the ledge, and the dive at a hero on a ledge.

Mutation checks: with the old five-tile ledges the first test makes 16 climbs of 24 a side;
with the buried hull hurting, the third test and the dive test fail 16 checks between them
(0 drops of 4 unhurt at each wall); with the dive landing on what it meets, the dive test fails nine
(it ends on the ledge at 224, not the floor).

Full suite on this PC: its count is in the pull request's description and on the workbench.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Kettleforge Lift is walked on the new jump. Nine arenas are not yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | Durgan's ledges, opening and dive hold. A ledge is still a perch nothing reaches in phase 1. Nine guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

Gloamweaver in boss practice (`-- --practice=4`), then the Haar Wyrm's neighbours in the rush's
order, one a pass, asking the same of each: can the hero reach the opening by playing, and does
the obvious way to it cost him. For Durgan, later: something that asks a hero off a ledge in
phase 1 (a stomp that shakes the ledges, or a dive that marks the ledge he stands on). For an art
pass: the Foreman's narrow pound tell and his sprite's height over his body. A body in the west
wall still shows through the Root Chamber's west door.
