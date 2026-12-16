# Pass 736: the core's beam marks the ground a standing body burns on

Date: 2026-12-15. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on in the
rush's order to the Everbloom's veins (`-- --practice=12`), whose first round (pass 718) left
open that on the top ledge a step is a poor answer to a flat line, that the core's code drawing
is crude, and that there is no fight frame of it on the workbench. No PixelLab generations or
Autosprite credits were spent: three guardian bases already wait on Sean's OK (the limit of
three), and nothing here touches a sprite.

## Audit

A scripted hero with the shaft's practice kit played the sealed shaft in both phases, standing
on each of the climb's 19 ledges while a volley was fired at him, and the line's slant and
where it crossed his ground were measured at every one.

- **Nothing was marked on the ground.** Every guardian's blow since pass 726 marks what it
  reaches on the ground from the tell's first frame. The beam marked nothing. Its two closing
  edges (pass 718) draw the band in the air, which reads on a steep line because the band comes
  down on his head; it says nothing about how far along his own ledge the burn lies.
- **And the one line that needs saying so is the flat one.** Of the 19 ledges, 15 take a line
  steeper than 69 degrees and three between 45 and 59. The top ledge beside the core takes one
  at 17.9 degrees: it runs almost along the ledge, so a step slides down it and clears only in
  the tell's first third, where elsewhere two thirds will do. Pass 718 left that as it stood
  and held it with a test; what it never did was tell the player, who learns it by being burned.
- Everything pass 718 held still holds: each of the climb's 18 legs is one jump, every vein is
  cut by a standing slash from the ledge two rows under it and costs nothing to touch, nothing
  thrown cuts one, a step or a dash leaves the line, and the fanned pair spares who stands.
- Measured at the feet, a mark would lie to one side of him. On the ledge at row 17 the line
  crosses the ledge's top 26 px west of where he stands, and on the top ledge 84 px east of it,
  because the lance passes through his body well above his feet and goes on to the floor.

## What changed

Design bible 8.9; `docs/art/guardian-briefs.json`; `CoreBeam`; `workbench/capture/shot.gd` and
`workbench/capture/capture_all.py`.

- **The ground a standing body burns on is marked** (`CoreBeam.ground_mark`, `mark`, measured
  once on the tell's first frame). A bar of the core's own light on a dark bed, with a post
  standing at each end, lies on the surface the hero stands on, or on the first ground under
  him if he is in the air (`MARK_DROP` 240 px), over the whole stretch of it a standing body is
  burned on.
- **Measured at a standing body's own middle, not at its feet**, because that is the height the
  lance burns him at. The stretch runs `REACH` (12 px, what the hit check allows) over the sine
  of the line's slant, capped at `MARK_MAX` 220 px, clipped to the ground that is actually
  there, and rounded out to whole pixels so the bar is drawn on the grid and is never narrower
  than the burn.
- **So the mark grows as the line flattens.** Under a steep line it is the burn's own 26 px
  under his feet; along the top ledge it runs 78 px, three times as far. The mark itself now
  says that a step along that ledge will not leave it, and that the jump or the dash is the
  answer there. Nothing about the lance, its damage, its reach or its timing changed.
- **It holds where it was aimed.** Like the avatar's drive (pass 735) and the Thane's leap
  (pass 732), it does not follow a hero who walks off it mid-tell. The fanned pair of the
  second phase marks beside him and never where he stands; on a ledge narrower than the fan
  there is nothing to mark, which is the truth, because nothing of that volley reaches a hero
  who stands. The Heart's beams in phase 3 carry the same mark.
- **The workbench has its first fight frame of the veins**, `fights/core-beam-tell.png`: two
  thirds through the tell, the hero on the top ledge beside the core, the shallow line coming
  down from the eye between its two closing edges and the long bar lying along the ledge under
  his feet with a post at each end. The capture scene learned a `beam:` moment
  (`Shot.moment`), because a beam is no state of the core's own. Looked at at 1x and 2x; the
  first try stood the hero a tile low (`--shot-at` counts to the bottom of a tile row) and
  caught him on a ledge with a steep line, which is the picture that says least.

## Tests

Three new tests in `tests/test_veins_arena.gd`.

- `test_the_beam_marks_the_ground_a_standing_body_burns_on`: nothing is marked while it
  watches; in both phases, on the lowest ledge, two middle ones, the ledge under the core and
  the top one beside it, the mark is up on the tell's first frame, lies on the ground he stands
  on, covers where he stands and is clipped to the ledge; and what is marked is what burns, at
  both ends of it, a body a pixel onto the mark burned and one three pixels outside it spared.
- `test_the_mark_holds_where_it_was_aimed_and_grows_as_the_line_flattens`: the line onto a
  middle ledge is steeper than 70 degrees and the one onto the top ledge shallower than 30; the
  mark holds where it was drawn while he walks the length of the tell; under the steep line it
  is the burn's own width, along the top ledge at least three times that, and never past
  `MARK_MAX` either way.
- `test_the_fanned_pair_marks_beside_him_and_never_where_he_stands`: on four ledges and the top
  one, each beam of the pair that has ground under it marks beside him, never on where he
  stands, and on the ground he stands on.

Pass 718's six tests still hold unchanged.

Mutation checks. With `mark` left empty, the first test fails on the mark being up at the
tell's first frame, lying on his ground, covering him and burning what it marks (8 checks).
With it measured at the feet instead of a body's middle, 14 fail: on the ledges at rows 17 and
12 the mark no longer covers where he stands, and at rows 62, 34 and 17 its ends neither burn
nor spare what they say. With it measured every frame instead of once, it follows him off and
both "holds where it was aimed" checks fail. With the stretch fixed at `REACH` whatever the
line's slant, 9 fail: the top ledge's mark is no longer three times the steep one's, and at
rows 17 and 12 a body three pixels outside the mark is burned all the same.

The full suite was run locally and is not a clean measurement this pass: another application
held this PC at 100% CPU throughout (a game and its launchers, 20,000 s of CPU on one process),
and the run was cut off by its own timeout before the summary. Every test that failed is a
performance budget and every one failed by a wide margin that has nothing to do with this pass:
`test_every_room_loads_and_settles_inside_the_budget` reported 17 rooms over the 500 ms load
budget (haar/lampwick at 1424 ms against a 693 ms worst last pass) and four settled rooms over
8 ms a frame (boughs/north_bough at 21.54 ms), `test_spires_rain_stays_cheap` 11.55 ms,
`test_every_boss_fight_holds_the_frame_budget` four arenas, `test_the_boss_rush_and_damage_
numbers_stay_lean` one, `test_every_foes_spoils_rest_in_its_room` four, and the two journey
soaks spikes of 77 to 123 ms in `heartwood/taproot_vault`. Run again on their own, with the
machine still loaded, all seven fail the same way; nothing this pass touches any of those rooms
(the mark is measured once per beam, in the Veins and the Heart alone). CI's `test` job runs
the same suite on a clean runner and is the measurement that counts for this pass; it is green.
Everything else in the local run passed, the Veins' nine tests included.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged; three guardian bases wait on Sean's OK. |
| Bosses | 10 | 99 | The beam's burn is read off the ground before it comes, and the flat line along the top ledge says so itself. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round goes on in the rush's order: the Everbloom's heart (`-- --practice=13`), whose
first round (pass 719) left open that its code drawing is crude and that there is no fight
frame of it on the workbench. Ask of every attack: is it aimed at the hero; of every landing,
is it marked where he stands from the first frame; and of every arena, is there a surface a
hero can stand on where nothing in a phase reaches him. Still open and worth one small pass:
`fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png` frame both actors in the
bottom fifth of a crop clamped to a tall room's top, so the capture scene needs a way to sit
the crop on the ground the actors stand on. The marsh road's rain and fog overlay is still the
grade's first art defect, and old Hearthroot the first of pass 725's. The core's own code
drawing, a flat disc of petals around an eye, is still the weakest thing in its shaft.
