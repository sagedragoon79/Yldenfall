# Pass 768: the East Gate fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' texel
size) wait on his OK of the PixelLab bases, and three bases wait already, the limit. The third
is the pass 760 grade's second defect, "the camera is too far out ... a third to half of each
frame is solid tile or black void". Pass 767's "Next" named the East Gate, the other end of
the town.

## Audit

Took `hearthroot/east_gate` as the game frames it (`shot.tscn`). The 40x23 room sat in the
middle of the frame, a lit box in a wall of dark brick: fill over it, under it and down the
west side, the road in a tunnel through the west slab, and the stair's top landing running
into the fill with the Heartwood's door a tunnel too. About half the picture was fill.

The room is the lift's third stop (`LiftCage.STOPS` names the tile a ride sets you down on),
the door-fade tests' room (`tests/test_world.gd`), and one tablet test stands the hero on its
tablet's cell (`tests/test_systems.gd`). Its chest is in `GameState.MOVED_PICKUPS` (pass 508).

## Fix

- The room is 60x34 with `screens: 1, 1`, at 4, 0 as before.
- The old stair is cell for cell what it was, twenty columns east and eleven rows down: the
  road, the dip before the false wall, the hidden cache under the first step, the three steps
  of four tiles. The twenty new columns are road on the town's side, so the stair's mass stays
  what it was (112 cells of the 1,450 over the road) and everything new is open air.
- The roof is the West Gate's shallow vault: eight haunches at each wall, a crown of 42
  columns at row 2.
- Moved: the chest 20, 20 to 40, 31; the lift's cage 4, 19 to 24, 30 (and its stop); the
  gatekeeper to 28, 30; the tablet to 32, 30; the Heartwood's door to rows 15 to 18.
- Saves: `MOVED_PICKUPS` moves the chest, and the pass 508 move points at the new cell.
- **The lift's chain.** It was drawn 170 px long over the cage. Under the vault it ended in
  the open air, eighteen rows short of the roof (seen in the first screenshot of the new
  room). It now runs to the first solid tile over the cage and a tile into it
  (`LiftCage._hang`), never shorter than it was. Looked at the Tower Foot and Kettleforge too:
  the Foot's chain now runs up its whole shaft, out of the frame.

Looked at 1x beside the frame from before. The skyline runs wall to wall under the lamps and
banners, the chain hangs from the crown to the cage, and the stair rises at the east end.
Seen and left: the road is flat for thirty-five columns from the market's door to the dip;
the stair's face is three bare risers; the walls are bare under the vault.

## Test

- `test_the_east_gate_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 17
  checks): the size; one map cell where it was, beside Market Row; the camera's frame inside
  the room; both doors; the cage's tile, its stop and its chain into the crown; twelve hundred
  cells of air and no more than a seventh brick; the old stair's rows; the longer road; the
  vault; the chest's two moves and a save older than pass 508; the bible.
- Mutation checks: with the chain left at its old length, one check fails (170 px, to y 282);
  with `screens: 1, 1` taken out of the room, one check fails.
- `tests/test_systems.gd`: the tablet test stands on the tablet's new cell.
- The full run passed 52,282 checks of 52,284. The two misses are one test,
  `test_a_journey_after_the_end_stays_lean`, on its frame-time bound (a second worst frame of
  85.9 ms and of 54.4 ms, for 50), which this pass did not touch. Run alone straight after, it
  passed all 18 checks: the PC was busy through the long run, so the clock was not the
  build's. CI ran the same test on a quiet machine and passed.

## Bible

New section 12.193; 3.3 counts 20 rooms sixty tiles wide and names the East Gate; 12.1 lists
it among the rebuilt rooms.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Six rooms fill the view, both of the town's gates among them; 53 single screens and the other forty-wide rooms are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the plaza, then the rest of
  Hearthroot and the Spires' single screens.
- The pass 765 grade's first defect: terrain tiles (edge, corner and cap pieces, interiors
  that darken away from the rim). Its second: a rim or lighter band on every actor.
- The flaky guardian-tell check (`test_every_guardian_tell_is_heard_as_it_starts`): seed
  Snapcrown's choices or drive his bite.
- An independent grade is due at pass 770 (the last was pass 765).
- Still open: the core's beam and the Kettleforge hit (pass 760 grade); the crystal spikes'
  marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms room budget (pass 746); the 13th
  palette ramp, waiting on Sean (pass 740).
