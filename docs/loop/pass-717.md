# Pass 717: the avatar's rain reaches you on the planks and the dais, and its opening costs nothing to stand in

Date: 2026-12-12. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes the Everbloom's avatar, the
eleventh guardian of the rush. No PixelLab generations or Autosprite credits were spent: the
avatar is drawn in code.

## Audit

A scripted hero with the Climbing Glove, the Rune Dagger, the Delver's Pick, the Featherstep
Boots, the Deluge, the Elven Stride, Emberfall, the Tempest Lance, Wisplight, the Seer's Lens,
the Stillstone and the Severance (the practice kit for this door) played, with the real
controller in the real sealed throne hall, each thing the fight asks of him. With the dagger in
his off hand he has no shield, so nothing here is parried.

- **The cleave held.** A step back from the tell's start clears it from 30, 50 and 70 px, in
  both phases, the second swing included.
- **The lunge held.** It reaches a hero up to about 145 px away. A jump back as it drives clears
  it from 80, 110 and 140 px in both phases; a run back clears it from 120 px. A jump straight up
  clears the blade and comes down on the avatar, for a touch: the answer is away, not up.
- **The pull held.** A run or a dash against it clears the burst from 60 and 140 px in both
  phases. Stood in, it drags him to the ring and costs.
- **The planks and the back of the dais were refuges.** Older than the new jump. A hero on
  either hanging plank (80 px up), or at the back of the throne's dais, who only walked against
  the pull lost nothing in 25 s, with a dagger and two spells to throw down. The avatar walked
  under him and cleaved the air (nine cleaves in 25 s in its second phase); its lunge passed
  under him; its rain rose from the floor below.
- **The rain reached nobody who stood still.** Six spikes from 36 px out, 26 px apart, end
  166 px from the avatar, and it cast the rain only at a hero 170 px or more away. On the dais
  side the spikes were cast inside the dais's stone.
- **Reeling or spent, it cost 16 to touch.** A hero who ran right in to it in the 0.7 s after
  its burst, or the 1.2 s after a parry, lost a touch (as with the nine guardians before it).

## What changed

Design bible 8 (the openings table) and 8.9; `docs/art/guardian-briefs.json`; `EvilAvatar`,
`CrystalSpike`.

- **It does not swing at air** (`over_the_blade`, `BLADE_REACH_UP` 40 px). A hero whose ground
  is more than 40 px over its feet stands over the greatsword. It walks under him and rains,
  and it may rain twice running there; the pull still comes every fourth attack.
- **The rain runs to two spikes past the hero and follows the ground** (`rain_spots`,
  `ground_under`, `SPIKES_PAST`, `SPIKES_MAX` 26). Never fewer than six spikes. About the hero
  the spikes rise from what he stands on, so from his plank; elsewhere from the floor, under the
  other plank too. The line climbs the dais (`SPIKE_CLIMB` 64 px) and ends at a wall. With the
  avatar right under him the line is laid about him. A held jump from 3 to 15 frames before the
  stab clears it at 120, 200 and 400 px and on the plank; a run from the cast gets out past its
  end.
- **The whole line is marked as it is cast** (`CrystalSpike.marked`, `MARK`). Each spike of the
  avatar's rain shows a sliver of pale light over a dark seam from the cast until its own
  warning, so a line that takes a second and a half to arrive shows where it ends at once. A
  Crystal Dwarf's spikes are unchanged.
- **Reeling or spent, it costs nothing to touch** (`harmless_to_touch`, `TOUCH`). The cost is
  set with the state, so the frame a parry opens it is free too.

Pictures looked at: the rain just cast, at the game's view and cropped at 2x, with the hero on
the floor and on the west plank. The first take showed two faults. The marks, drawn in the
spikes' own magenta, vanished into the Evercrown's magenta floor; they are pale slivers over a
dark seam now and read clearly along the whole line. And with the hero on the west plank, spikes
rose from the east plank as the line passed it; they rise only from the ground he is on. The
dais was not caught in a picture (the capture scene does not wake the fight with the hero put
there); the tests play it.

Seen in the pictures, and not fixed here: the avatar is flat blocks of two colours beside a
PixelLab hero, the weakest drawing in its own hall. That is its art pass.

## Tests

New `tests/test_avatar_arena.gd` (seven tests).

- `test_no_plank_is_out_of_its_reach`, `..._in_its_second_phase`,
  `test_the_dais_is_not_out_of_its_reach`: the hero holds the west plank, the east plank and
  the back of the dais against the pull for up to 12 s. He is struck, the avatar rains on him,
  and it never winds up a cleave or a lunge under him.
- `test_the_rain_runs_to_two_spikes_past_him_and_is_jumped_or_run_from`: at 120, 200 and
  400 px standing costs, the line runs past him, three jump timings clear it and a run clears
  it; every spike of the line is marked from the cast, and a dwarf's is not.
- `test_the_rain_rises_from_the_plank_he_stands_on_and_climbs_the_dais`: where each spike
  rises with the hero on a plank, under the other plank, on the floor and on the dais; none is
  cast inside stone; standing on the plank costs and a jump there clears it.
- `test_reeling_or_spent_it_costs_nothing_to_touch`: cuts right against it while it reels and
  while it stands spent cost nothing and land; walking or recovering, its touch costs.
- `test_the_lunge_is_jumped_back_from_and_the_pull_is_run_from`: both phases.

Mutation checks: swinging at air again, 6 checks fail (the dais costs nothing, it cleaves and
never rains); with the touch always charged, 3 fail; with six spikes again, 11 fail (the plank
costs nothing, 200 and 400 px cost nothing); with every spike on the floor, 5 fail; unmarked,
1 fails; rising from any plank at his height, 1 fails.

Full suite on this PC: 44,255 checks passed and 4 failed. Three were timing budgets on a busy PC
(a 83.7 ms frame in the journey soak, two room loads over 500 ms, one room's frame budget); all
three pass run on their own. The fourth was `test_every_opening_the_table_names_a_parry_for_opens_on_a_parry`:
it reads 3,000 characters of the openings table, and the avatar's longer row pushed the last
row out of that window. It reads 4,000 now and passes. CI ran the whole suite again on that
commit.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The throne hall is walked on the new jump. Two arenas are not yet (the veins and the heart). |
| Art cohesion | 15 | 98 | Unchanged. The avatar's own drawing is far below its hall. |
| Bosses | 10 | 98 | The avatar reaches a hero anywhere in its hall, its rain says where it ends, and its opening costs nothing to stay in. Two guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

Pass 718 takes the Everbloom's veins in boss practice (`-- --practice=12`), then its heart,
asking the same of each. Pass 720 is the independent grade. For the avatar, later: its art (a
PixelLab base, after the three bases that wait for Sean); a jump straight up over the lunge
comes down on it, so the lunge's tell could say "away"; a fight frame of it for the workbench
(the tell frame crops the hero out: stand him nearer than `--hero=400,240` allows, or widen the
crop for a guardian). For the Warden: its art (the base waits for Sean); a fight frame of it; the
plank is out of the wave's and the slam's reach. For the Likeness: draw the shadow from the
hero's PixelLab sheets. For Thane Vorrund: a fallen pose, a mark for when to turn the glass. For
Skyrend: a streak along the stoop. For Snapcrown: a thicker vine. For Gloamweaver: the high
ledge, the faint floor shadow, a cut of her own for the ride. For Durgan: a phase 1 that asks a
hero off a ledge. A body in the west wall still shows through the Root Chamber's west door.
