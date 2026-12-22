# Pass 777: the Ore Vault fills the view

**Why this pass.** No new note from Sean. The queue's first two items (the guardians' flat
shading and texel size) wait on his OK of the PixelLab bases, three bases already waiting,
the limit. Pass 776's "Next" named the rooms the pass 770 grade named; of those, the
Windloft (a boss arena), the Drowned Market (a large NPC hub) and the Veins (tied to the
Everbloom boss) carry more regression risk than a plain storage room for an unsupervised
pass, so this pass took the Ore Vault, one of the Tower's other rooms that list named.

## Audit

Took `tower/ore_vault` as the game frames it (`shot.tscn`). The room was one old screen,
40x23: a lit box in a wall of brick that filled over half of the frame, under a flat roof,
with the Iron Dwarf guarding a one-way platform above a sub-vault, where a cracked stone
and its seal hide two chests and a Mana Dew, and a door east to the Tower Foot.

Read elsewhere, by cell: the two chests, the Mana Dew and the cracked stone's cells (and its
seal's) in a save's `collected` (`GameState.MOVED_PICKUPS`); the seal's cell grown by pass
508 (`GameState.GROWN_GATES`); the seal's cell again in `tests/test_reachability.gd`'s
`FRACTURE_SECRETS` (the Lithic Fracture gating).

## Fix

- The room is 60x34 with `screens: 1, 1`, at 13, -2 as before.
- What was played is kept: the Iron Dwarf, the one-way platform, the cracked stone and its
  seal, the two chests and the Mana Dew, cell for cell, eleven rows down. No column moved:
  the extra width went in east of the hall, between it and the door.
- The door east to the Tower Foot is the same four cells of the east wall, now at the room's
  new east edge.
- The roof is the gates' shallow vault (12.192): eight haunches a side from row 9 up to a
  42-wide crown at row 2.
- The hall runs on east past the platform and the Iron Dwarf to the east wall, 31 columns
  where it was 11.
- `GameState.MOVED_PICKUPS` carries the two chests, the Mana Dew and each cell of the
  cracked stone and its seal; `GameState.GROWN_GATES`'s seal entry moved both its cells down
  the same eleven rows, keeping the offset pass 508 recorded. `FRACTURE_SECRETS` in
  `tests/test_reachability.gd` was updated to the seal's new cell.

Looked at 1x beside the frame from before. No fill is in the picture, the vault frames the
hall, and the Iron Dwarf stands in the brighter light near the door. Seen and left: the new
east floor is bare, with nothing dressed into it; the vault's haunches are plain stone, with
no lamp or rune marking the dwarves' hoard; the crack down to the sub-vault reads as a stray
patch of rubble rather than a door.

## Test

- `test_the_ore_vault_fills_the_view_and_keeps_its_map_cell` (`tests/test_rooms.gd`, 26
  checks): the size; one map cell where it was; the camera's frame inside the room; the
  door's edge; the ten moved pickups and an old save's `collected`; the grown gate; the
  tablet and the chest's gold; the row count; the platform, door, Iron Dwarf, cracked stone
  and seal, and the two chests and Mana Dew, eleven rows down; the door's four cells; the
  roof's vault; the bible.
- Mutation checks: with one `MOVED_PICKUPS` entry taken out, the matching check fails; with
  the vault's margin sequence changed by one, the roof check fails.
- `test_fracture_caches_need_the_fracture_spell` (`tests/test_reachability.gd`) was run
  after the `FRACTURE_SECRETS` fix and passes at the seal's new cell.
- The full local run (52573 checks, 0 failed) and CI (test and mix) ran on this pass; their
  results are in the pull request and in the workbench's done entry.

## Bible

New section 12.202; 3.3 counts 27 rooms a screen and a half wide and lists the Ore Vault
among those rebuilt.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Fifteen rooms fill the view, the first of Kettleforge's ore workings; 46 single screens and the other rooms 23 tiles tall are still windows in the trunk. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rebuild more rooms to fill the view, one or two a pass: the Windloft, the Drowned Market
  and the Veins need more care than an unsupervised pass gives them (a boss arena, a large
  NPC hub, and a boss-tied vertical shaft); other Tower rooms are safer next, then the Sky
  Spring and the Roost (60x29).
- Dress the Ore Vault's new east floor and its vault's haunches (a lamp or rune marking the
  dwarves' hoard), and make the crack to the sub-vault read as a door rather than stray
  rubble.
- Dress the Crown Lookout's new east floor and its floor shaft's mouth (a grate or rail), and
  give the Gear Bats a ledge or a bell-rope near their roost to say why they are there.
- Dress the Bell Loft's beam (a bell frame and wheel, a set piece) and open a louvred window
  in its roof.
- Dress the spire's face at the Spire Foot: a door frame and sill round the conduit gate,
  and copper running up the wall from the conduit (a set piece).
- Draw the rod on the Broken Shrine's stair (a set piece), so the tablet's second page is true.
- A room's top row is always brick: let a room open its roof to the sky (a `sky:` span in
  the header, or a tile the ring test allows), so the Spires' rooms stop reading as vaults.
- Furnish the King's Hall (a throne on the dais, a long table or hearth in the west bay) and
  build something in the plaza's hall.
- The pass 770 grade's new defects: water and falls, banded light shafts, hut variants, the
  minimap's slab.
- The pass 765 grade's first defect: terrain tiles. Its second: a rim on every actor.
- The flaky guardian-tell check (`test_every_guardian_tell_is_heard_as_it_starts`).
- Still open: the core's beam and the Kettleforge hit (pass 760 grade); the crystal spikes'
  marks and the Wyrm's geyser; Gnarlmaw's crack; the 100 ms room budget (pass 746); the 13th
  palette ramp, waiting on Sean (pass 740).
- The independent grade due after this pass is not due: the last was taken after pass 775,
  and it runs every fifth pass; it is due after pass 780.
