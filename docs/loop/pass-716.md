# Pass 716: the Warden's wave crosses the ledges, its thrust draws its line, and a swimmer can cut it

Date: 2026-12-12. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes the Drowned Warden, the tenth
guardian of the rush. No PixelLab generations or Autosprite credits were spent: the Warden is
drawn in code, and its PixelLab base still waits for Sean's OK (art pass 11).

## Audit

A scripted hero with the Climbing Glove, the Rune Dagger, the Delver's Pick, the Featherstep
Boots, the Deluge, the Elven Stride, Emberfall, the Tempest Lance, Wisplight, the Seer's Lens,
the Stillstone and the Severance (the practice kit for this door) played, with the real
controller in the real sealed Wellspring, each thing the fight asks of him. With the dagger in
his off hand he has no shield, so nothing here is parried.

- **The wave held.** On an island a jump from 16 to 40 frames ahead of it clears it. From the
  water a dive begun as the arms go up takes him under it; floating at the surface it takes him.
  A jump out of the water clears it only in a narrow window (one timing in six): the dive is the
  swimmer's answer, as the bible says.
- **The geyser held.** A step off the boil clears the column from an island, from the water and
  from the plank. Stood in, it lands (and it reaches the plank).
- **The undertow held.** A run away from an island, a swim away, and a jump up from the step
  onto the ledge all clear the pull and the slam. Stood in, it costs. From the step a run alone
  does not (the ledge's 48 px face stops him): the jump is the answer there.
- **The thrust held, but its window was not marked.** Backing out of its reach clears it. A
  jump clears it only after the aim sets, and the aim set for the tell's last three tenths with
  nothing to show it: 0.18 s before the blow, 0.14 s in the third phase. A jump before that is
  followed up.
- **The back of either ledge was a refuge.** Older than the new jump. With the hero at the back
  of the entry ledge or the far one, the Warden waded to the pool's edge and thrust at the air
  150 px short of him; its wave ran 40 px under his feet; its geyser keeps to the pool. In
  phases 1 and 2, the first two thirds of its life, he lost nothing in 25 s, with a dagger and
  two spells to throw. Only the third phase's undertow dragged him off.
- **Hanging open, it cost 14 to touch.** A hero who went right in to it in the 1.3 s after a
  geyser lost a touch (as with the Foreman, Durgan, Gloamweaver, Snapcrown, Skyrend, Thane
  Vorrund and the Likeness).
- **A swimmer could not cut the opening.** The spout left the Warden's feet 10 px over the
  surface, and a swimmer's cut passed 2 px beneath them: five cuts landed from an island and
  none from the water, where the geyser most often finds him.

## What changed

Design bible 8 (the openings table) and 8.10; `docs/art/guardian-briefs.json`; `DrownedWarden`,
`TidalWave`.

- **The wave crosses the ledges** (`TidalWave._ground`, `CLIMB_MAX` 96 px, `CLIMB_SPEED`
  600 px/s). Past the pool's edge its foot rises onto whatever solid stone stands in the water
  under it, so it breaks over the steps and washes across the ledge, and it ends on the wall. On
  the ledge a jump from 16 to 36 frames ahead of it clears it, the same answer as on an island.
- **It does not stab at air** (`in_thrust_reach`). The Warden thrusts only where the trident can
  reach the hero from its fist; anywhere else in range it raises the wave.
- **The thrust's aim sets 0.25 s before the blow in every phase, along a drawn line**
  (`AIM_SET`, `aim_set`, `thrust_line`). A line of the spring's light runs from the tines to the
  end of the thrust's reach, brightening to the blow, with a mark at its end. A jump from 0.3 to
  0.05 s before the blow clears it in all three phases.
- **Reeling or hanging open, it costs nothing to touch** (`harmless_to_touch`, `TOUCH`). The
  cost is set with the state, so the frame a parry opens it is free too.
- **It hangs open with its feet in the water** (`HANG_DEPTH`, 6 px under the surface). A
  swimmer's cut reaches it: three or more cuts land from the water in the 1.3 s.

Pictures looked at: the thrust's tell at the game's view, with the aim set. The line runs from
the tines past the hero to its end mark and reads against the dark water; I raised its opacity
after the first picture. The wave on the entry ledge, in a narrow crop (the capture scene's
view): it stands on the ledge's stone beside the hero. The climb over the steps was not caught
in a picture; the tests play it.

Seen in the first picture, and not fixed here: the Warden is flat blocks of one cream and one
green, far below the rooms around it. That is its art pass, which waits on Sean's OK of the base.

## Tests

New `tests/test_warden_arena.gd` (six tests).

- `test_no_ledge_is_out_of_its_reach`: the hero stands at the back of each ledge for 12 s in
  phases 1 and 2; it costs him, and the Warden never thrusts.
- `test_the_wave_crosses_the_ledge_and_a_jump_clears_it`: a wave's foot is on the ledge's stone,
  on the step and on the surface as it passes him there; it ends on the wall; three jump timings
  clear it on the ledge and three on an island.
- `test_the_wave_is_dived_under_from_its_tell`: floating costs; a dive from the tell does not.
- `test_the_thrusts_aim_sets_a_quarter_second_before_the_blow_in_every_phase`: in each phase,
  standing costs, three jump timings clear it, a jump before the set is followed up and a run
  from the tell's start clears it; the set aim holds when he moves, and the line is the reach.
- `test_hanging_open_it_costs_nothing_to_touch_and_a_swimmer_cuts_it`: the geyser, a step
  aside, then cuts right against it from an island and from the water for nothing; wading it
  costs a touch, reeling it does not.
- `test_the_undertow_is_run_from_or_jumped_out_of`.

`test_every_guardian_tell_is_heard_as_it_starts` fought the Warden from the door, where it now
raises waves and never thrusts: the thrust's tell is driven from beside the hero (`DRIVEN_TELLS`).

Mutation checks: with the wave's climb taken out, 7 checks fail (the ledge costs nothing in
either phase, the foot stays on the surface); with the touch always charged, 3 fail; hanging
10 px over the surface, the swimmer lands no cut (1 fails); with the aim set at the old seven
tenths, the third phase's jump at 0.25 s is cut and the set comes 0.13 s before the blow
(2 fail); thrusting at air again, both phases fail the no-thrust check (2 fail).

Full suite on this PC: 44,175 checks passed and 2 failed, both in `test_every_opening_the_table_names_a_parry_for_opens_on_a_parry`: the Warden's row in the openings table names a parry now, and the test had no arena mapped for it. With the row mapped the test passes (a parry opens the Warden); CI ran the whole suite again on that commit.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Wellspring is walked on the new jump. Three arenas are not yet (the Everbloom's forms). |
| Art cohesion | 15 | 98 | Unchanged. The Warden's own drawing is the weakest of the guardians'. |
| Bosses | 10 | 98 | The Warden reaches a hero anywhere in its room, its thrust says when and where, and its opening can be cut from the water and costs nothing to stay in. Three guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

Pass 717 takes the Everbloom's avatar in boss practice (`-- --practice=11`), then its veins and
its heart, one a pass, asking the same of each. For the Warden, later: its art (the base waits
for Sean); a fight frame of it for the workbench (add `sunken/wellspring` to `GUARDIAN_TELLS`
in `capture_all.py`); a jump out of the water clears the wave at one timing in six, so the tell
could say "dive" to a swimmer; the plank is out of the wave's and the slam's reach, and only the
thrust and the geyser answer a hero who stays on it; the capture scene cannot frame a wave on a
ledge. For the Likeness: draw the shadow from the hero's PixelLab sheets. For Thane Vorrund: a
fallen pose, a mark for when to turn the glass. For Skyrend: a streak along the stoop. For
Snapcrown: a thicker vine. For Gloamweaver: the high ledge, the faint floor shadow, a cut of her
own for the ride. For Durgan: a phase 1 that asks a hero off a ledge. A body in the west wall
still shows through the Root Chamber's west door.
