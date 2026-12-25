# Pass 798: the Gloamweaver can be read in the fog

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue: the pass 797 grade
found the Gloamweaver "nearly unreadable", and the pass 796 grade "a flat, see-through grey shape in grey fog". A run had
chosen this pass and been cut off before it changed anything.

## Fix

- **Parted by value.** `tools/art/gloamweaver_polish.py` repaints her Autosprite poses without redrawing them: a dark violet
  body and veil, bone legs and silk, a cold light on her back, and a bone face with two slanted amber eyes, shut when she
  lies fallen.
- **Her own light.** A row in `FoeLight.GUARDIANS` and one in `ACCENTS`. The room's fill had lifted her body to the fog's grey.
- **Solid or hidden.** A tell drew her at 80% under a 60% white wash, which is what looked see-through. She is solid in every
  tell and wherever a light half clears the fog.
- **The tell gathers on what will strike.** A glint on her raised claws for the sweep and the web, on her eyes for the pounce
  and the drop. She draws in against the vault before a drop.
- **Her lanterns.** Their halos hang behind her, and the third moved 10 px back along her front leg: it had covered her face.
  That is the one hitbox that moved. No damage, time or reach changed.
- `--boss-hp` sets her phase, so her tells from the vault can be photographed.
- No PixelLab generations.
- Before and after: `shots/pass-798-gloamweaver.png`, the old above and the new below.

Tried and dropped: eyes drawn over the fog. Any lantern she still carries clears the fog about all of her, so they would
hardly ever have shown.

## Loading, found on the way

The local suite failed one test, on main as well: three rooms took 502 to 571 ms to load on this PC, over the 500 ms limit.
The limit stays. What was worked out again and again is now worked out once:

- The deep shade and the soffit shade keep each cell's dither pattern by the nine values that make it.
- A tileset is asked once per zone which rows it carries. It was looked up on disk for every cell.
- The ground's tiers come from one sweep, the grass lip works out each column's height once, and fire seals alike share a halo.

- The Veins paid 240 ms more on a first visit, to bake the stalk and its glow. Neither bake visits empty pixels now: 246 to 133 ms,
  and both images are the same to the byte.

Old and new code, run in turn three times on the same busy PC, mean load on a return visit: the Proving Scar 682 to 442 ms, the Veins 493 to 312,
Vorrhallow's rise 568 to 310. A fingerprint of every room's tiles, fill, lip and shades is the same before and after, in all 127.

The workbench's catalogue turned the Gloamweaver after her lanterns were hung, so her picture still had one across her face.
The stage hangs them again once she has turned.

## Tests

- `test_a_repeated_pattern_is_the_one_worked_out`, `test_the_swept_tiers_are_the_searched_ones` and
  `test_fire_seal_halo_runs_are_its_cells`: each shortcut against the long way round.
- `test_the_captures_stage_hangs_her_lanterns_the_way_she_faces`.

- `test_the_widow_is_dark_with_bone_legs_and_lit_eyes`: every pose, in her room's light.
- `test_her_tells_gather_on_her_claws_or_her_eyes`: played in the sealed chapel, all four tells.
- `test_she_hangs_upside_down_and_her_face_is_clear`: the drawing on the vault, and every lantern clear of her eyes.
- `test_each_foe_keeps_one_colour_of_its_own` found her first eyes too small to count for a guardian her size. The eyes grew.
- Mutation checks: no guardian row, no glint, the lantern back over her face, and no flip on the vault each failed.

The result of the full local suite is in the pull request.

## Bible

New 12.220. Section 8.3 says how she shows.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | The Gloamweaver stands off her fog; the Storm Ledge's bands and the plaza's towers are still flat. |
| Bosses | 10 | 99 | Her tells point at what will strike; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Danger zones still quiet: one danger brightness, a least height and a pulse (the Warden's waves look like water trim).
- Small foes and the orange thorns blend into the scenery (the boughs, the Storm Ledge).
- The Everbloom's heart, flat discs and spikes: paint it in parts, with `relined` and a row in `GUARDIANS`.
- The Wyrm's geyser tell still sends two dotted lines: give it water, through `TellStuff`.
- The Storm Ledge's smooth wavy bands and the plaza's rows of towers.
- The plaza's orange trestle and doorways with no building, and the Deep Roots' flat green scaffold.
