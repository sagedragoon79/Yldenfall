# Pass 719: the Heart held on the new jump, and its wave is laid on the floor from the gather

Date: 2026-12-12. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes the Heart of the Everbloom,
the thirteenth and last guardian of the rush. No PixelLab generations or Autosprite credits were
spent: the heart, its root and its spikes are drawn in code.

## Audit

A scripted hero with the practice kit for this door (the Glove, the Rune Dagger, the Delver's
Pick, the Featherstep Boots, the Deluge, the Elven Stride, Emberfall, the Tempest Lance,
Wisplight, the Seer's Lens, the Stillstone and the Severance) played, with the real controller in
the real sealed chamber, each thing the fight asks of him.

- **The ledges held.** Each ledge is one jump from the floor under it: 64 px against a 68.6 px
  jump, from six places tried.
- **The opening is reached by playing.** The root called with him 60, 150 and 300 px from the
  heart, he walks in and cuts it for 82, 82 and 76 of its 300 in phase 1 (68, 68 and 60 in
  phase 3, where he leaves at the flash). From 500 px he lands 30. It costs him nothing, and
  the bound heart costs nothing to touch.
- **The seeds held.** A slash cracks the one sown on him at any point of its 42-frame tell, on
  the floor or a ledge, and the two beside it do not reach him. Walking clear needs a start in
  the first 6 frames; a dash, the first 18. Pressing on is the answer, as the bible says.
- **The beam held.** A step leaves the line begun up to 24 frames into its 36 (18 of 27 in
  phase 3), from the floor and from a ledge; a dash later still. A jump straight up under a
  steep line is no answer, as in the Veins.
- **The burst held.** He walks out of it begun up to 24 frames into its 30-frame flash.
- **No refuge.** A ledge is over the wave, but the seeds are sown on him and the beam is aimed
  at him wherever he stands.
- **The wave was the fault, three ways.** Its tell is crystal gathering on the floor under the
  heart, and that was the one place the wave never struck: the first spikes rose 24 px to either
  side, so a hero stood under the heart was spared every wave. Its spikes stood 30 px apart,
  and a spike and the hero together are 26 px wide, so he could stand between two (found at
  39 px out). And nothing in the tell said how far the wave ran (234 px each way).

## What changed

Design bible 8.9; `docs/art/guardian-briefs.json`; `EvilHeart`.

- **The wave is laid on the floor from the gather** (`EvilHeart.gather`, `wave_cells`,
  `WAVE_GAP` 24 px, `WAVE_SPIKES` 10). As the crystal gathers, every spike of the wave is
  marked where it will rise for the whole tell, with the mark the avatar's rain got in pass 717
  (`CrystalSpike.marked`). One spike stands under the heart and rises first; ten more follow to
  either side, 24 px and 0.07 s apart, to 240 px. No place within the wave's reach is stood
  through. A jump as the wave is loosed clears it under the heart; farther out it is jumped as
  it comes; past the last mark it does not reach. Damage, the tell's length and each spike's
  own timing are unchanged.

Pictures looked at: the gather early and late, the first spikes up, and the wave running, at the
game's view. The marks read as a row of pale slivers along the magenta floor from one ledge's
foot to the other's, and the red arc of the gather sits in the middle of them over the spike
that rises first.

Seen in the pictures, and not fixed here: the heart is a flat disc with spikes, the same crude
drawing as the core in the Veins, in front of a painted chamber. That is its art pass.

## Tests

New `tests/test_heart_arena.gd` (five tests).

- `test_each_ledge_is_one_jump_from_the_floor`.
- `test_the_bound_heart_is_walked_to_and_cut`: both phases, from 60 px either side, 150 px and
  300 px; at least 48 cut each bind, nothing lost.
- `test_the_wave_leaves_no_place_to_stand_and_is_jumped`: stood at 0, 12, 24, 36, 120, 200 and
  240 px it costs; past the last spike and on a ledge it does not; the jumps that clear it.
- `test_the_wave_is_laid_on_the_floor_from_the_gather`: 21 spikes, all marked, one under the
  heart, none farther than the gap from its neighbour, none risen in the tell, the middle one
  first; by a wall the wave stops at the wall.
- `test_the_seeds_the_beam_and_the_burst_are_answered_on_the_new_movement`.

`test_the_hearts_attacks_are_telegraphed` (test_boss) now starts the wave with `gather()`.

Mutation checks: with the old 30 px gap, 1 check fails; with no spike under the heart, 5 fail;
with unmarked spikes, 1 fails.

Full suite on this PC: 44,542 checks passed and 3 failed, all wall-clock budgets in three tests
(`test_the_boss_rush_and_damage_numbers_stay_lean`: one rush arena's load at 656 ms;
`test_every_room_loads_and_settles_inside_the_budget`: four rooms' loads at 504 to 805 ms;
`test_every_foes_spoils_rest_in_its_room`: one room's frame at 18.85 ms). None of them touches the
Heart. Run on their own straight afterwards, all three passed (10 checks, 0 failed): the PC was
busy during the long run, as in passes 714 and 718.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Every guardian's arena is walked on the new jump. |
| Art cohesion | 15 | 98 | Unchanged. The heart's and the core's own drawings are far below their rooms. |
| Bosses | 10 | 99 | The heart's wave shows where it runs and strikes where it gathers. All thirteen are checked. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

Pass 720 is the independent grade. Sean's first item (walk every zone on the new feel) is done
for the thirteen arenas, the Stillstone climbs and the pogo routes; what is left of it is the
ordinary rooms, by hand. His second item goes round again from the first guardian with what each
pass left open. For the heart: its art (a PixelLab base, after the three bases that wait for
Sean); a fight frame of it for the workbench. For the veins: the core's art; the top ledge,
where a step is a poor answer to a flat line; a fight frame. For the avatar: its art; the
lunge's tell could say "away"; a fight frame. For the Warden: its art (the base waits for Sean);
a fight frame; the plank is out of the wave's and the slam's reach. For the Likeness: draw the
shadow from the hero's PixelLab sheets. For Thane Vorrund: a fallen pose, a mark for when to
turn the glass. For Skyrend: a streak along the stoop. For Snapcrown: a thicker vine. For
Gloamweaver: the high ledge, the faint floor shadow, a cut of her own for the ride. For Durgan:
a phase 1 that asks a hero off a ledge. A body in the west wall still shows through the Root
Chamber's west door.
