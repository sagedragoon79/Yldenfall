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

## Tests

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
