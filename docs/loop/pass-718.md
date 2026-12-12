# Pass 718: the veins held on the new jump, and the core's beam closes on its line

Date: 2026-12-12. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes the Everbloom's veins, the
twelfth guardian of the rush. No PixelLab generations or Autosprite credits were spent: the core,
its veins and its beams are drawn in code.

## Audit

A scripted hero with the Climbing Glove, the Rune Dagger, the Delver's Pick, the Featherstep
Boots, the Deluge, the Elven Stride, Emberfall, the Tempest Lance, Wisplight, the Seer's Lens,
the Stillstone and the Severance (the practice kit for this door) played, with the real
controller in the real sealed shaft, each thing the fight asks of him.

- **The climb held.** Each of the 18 legs from the lowest ledge to the top one is a single jump
  on the new jump.
- **The cuts held.** Every one of the six veins is cut by a standing slash from the ledge two
  rows under it, from either side. Standing against a vein costs nothing.
- **Nothing thrown cuts a vein.** The Deluge, Emberfall, the Tempest Lance, Wisplight and the
  Rune Dagger, cast along a vein's own ledge from 3 and 7 tiles off, leave it lit. The climb
  cannot be skipped from the floor.
- **The beam's answers held.** Stood in, it costs. A step clears the line when it begins up to
  30 frames into the 36-frame tell (22 of 27 below half); a dash clears it at any point of the
  first phase's tell and up to 26 frames into the second's. A jump straight up under a steep
  line stays in the line, which is right: the answer is sideways.
- **The top ledge is the one odd place.** On the ledge beside the core the line lies almost flat
  along the ledge, so a step slides along it: it clears only when begun in the first 18 frames
  (12 below half). A jump from then until the lance fires clears it, and so does a dash. The
  six veins are all below that ledge, so a hero who cuts them in order never stands there
  under fire. Left as it is, and held by a test.
- **The fanned pair held.** Stood between the pair he is spared on every ledge tried, from 95 px
  under the eye to 730 px below it. Walking on, he walks into one at 380 to 730 px.
- **No refuge.** The beams pass through ledges and walls, so no ledge is out of reach; a hero who
  stands anywhere is hit by every volley (14 in 30 s in the first phase).
- **The tell was a hairline.** One pixel wide, from an eye that is off the top of the view for
  most of the climb. It marked the line, but said neither how wide the lance burns (the lance
  is drawn 18 px wide) nor when: the only clock was the flicker's rate.

## What changed

Design bible 8.9; `docs/art/guardian-briefs.json`; `CoreBeam`.

- **The tell closes on its line** (`CoreBeam.edge`, `EDGE_OPEN` 22 px). As the line is drawn,
  two cyan edges stand 22 px to either side of it over a faint band of light. They close to the
  lance's half width (6 px) as it fires, slowly at first and fastest at the end, and brighten as
  they close. The band shows how far a step must carry him, and the closing counts down to the
  lance. Each beam of a fanned pair has its own, so the place to stand is the dark between two
  closing bands. The lance, its damage and its reach are unchanged.

Pictures looked at: the tell early and late and the lance, at the game's view, with the hero on
a middle ledge and on the top ledge. The band reads as a pale wedge about the red line against
the shaft's violet, where the hairline alone was easy to lose against the stalk. On the top
ledge the band lies along the ledge, which says at a glance that a step will not leave it.

Seen in the pictures, and not fixed here: the core is a flat disc with spikes beside its painted
veins and stalk, the weakest drawing in its shaft. That is its art pass.

## Tests

New `tests/test_veins_arena.gd` (six tests).

- `test_every_leg_of_the_climb_is_jumped_on_the_new_jump`: the 18 legs, each one jump.
- `test_every_vein_is_cut_from_the_ledge_under_it_and_costs_nothing_to_touch`: six veins, both
  sides.
- `test_nothing_thrown_cuts_a_vein`: four spells and the dagger, from 3 and 7 tiles.
- `test_a_step_or_a_dash_leaves_the_line_from_every_ledge`: both phases, the lowest ledge, a
  middle one, the one under the core and the top one; the step's and the dash's latest starts;
  the jump that is no answer under a steep line and is the answer on the top ledge.
- `test_the_fanned_pair_spares_who_stands_and_burns_who_walks_on`.
- `test_the_tell_closes_on_the_lance`: the edges start at 22 px, end at the lance's half width,
  only ever close, and close fastest at the end; a body whose side is 2 px outside the closed
  edge is spared and one 2 px inside is burned, on either side.

Mutation checks: with edges that never close, 4 checks fail; with a lance that burns 10 px wider
than its closed edges, 2 fail; with a linear close, 2 fail.

Full suite on this PC: 44,434 checks passed and 3 failed, all wall-clock budgets in two tests
(`test_a_journey_after_the_end_stays_lean`: a 115 ms frame and a second of 66 ms;
`test_every_room_loads_and_settles_inside_the_budget`: one room's load at 545 ms). Run on their
own twice they failed again, each time on different rooms, with other programs holding the PC at
about 40% load. Neither test touches the beam, and these budgets have failed here on unchanged
main when another program is busy (pass 714); CI's run is the one that counts for them.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Veins are walked on the new jump. One arena is not yet (the heart). |
| Art cohesion | 15 | 98 | Unchanged. The core's own drawing is far below its shaft. |
| Bosses | 10 | 98 | The core's beam says how wide it burns and when. One guardian is not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

Pass 719 takes the Heart of the Everbloom in boss practice (`-- --practice=13`), the last of the
thirteen, asking the same of it. Pass 720 is the independent grade. For the veins, later: the
core's art (a PixelLab base, after the three bases that wait for Sean); the top ledge, where a
step is a poor answer to a flat line (the core could hold its fire at a hero level with it, or
the ledge could sit lower); a fight frame of the shaft for the workbench. For the avatar: its
art; the lunge's tell could say "away"; a fight frame. For the Warden: its art (the base waits
for Sean); a fight frame of it; the plank is out of the wave's and the slam's reach. For the
Likeness: draw the shadow from the hero's PixelLab sheets. For Thane Vorrund: a fallen pose, a
mark for when to turn the glass. For Skyrend: a streak along the stoop. For Snapcrown: a thicker
vine. For Gloamweaver: the high ledge, the faint floor shadow, a cut of her own for the ride.
For Durgan: a phase 1 that asks a hero off a ledge. A body in the west wall still shows through
the Root Chamber's west door.
