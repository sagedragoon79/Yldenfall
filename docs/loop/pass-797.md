# Pass 797: the Drowned Warden keeps his colors

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue had waited for PR 870
(Thane Vorrund), which is merged: the room's light washed the Warden pale beside the hero, and a tell drew a gold line round
all of him (the pass 779 grade).

## Fix

- **His own light.** A row in `FoeLight.GUARDIANS` (a key and the room's cast) and one in `ACCENTS` (the spring's cyan, on his
  eyes and his chest lamp only). His verdigris was mint and his bronze straw.
- **The tell gathers on what will strike.** A glint on the trident's middle tine and a gold rim on its head, or a glint on the
  lamp as the undertow gathers. No rim or tint lies on his body. The light in the tines lets the bronze show.
- `Enemy` asks a foe where its glint sits (`glints_in`, `glint_point`) and whether it leans back (`rears`), so a guardian whose
  weapon is a part of its own can answer. No other foe's answer changed.
- `--boss-hp` sets the Warden's phase, so his late tells can be photographed. They never could be.
- No fight number changed. No PixelLab generations.
- Before and after: `shots/pass-797-warden.png`, the old above and the new below. The first draft hid his lamp under the gold,
  and hung the glint off the end of the tine; both were fixed.

## Tests

- `test_the_warden_keeps_his_colors_in_his_room`: five of his paints, no paler than painted and more saturated than the room's
  light alone leaves them. It caught the first key: the bronze was grayer than before, which the eye had passed.
- `test_the_wardens_tell_gathers_on_his_trident_or_his_lamp`: played in the real room, all four tells.
- `test_each_foe_keeps_one_colour_of_its_own` allows for a guardian's cast, now that one has both a cast and an accent.
- Mutation checks: no guardian row, no glint of his own, the glint on his fist, and a rearing Warden each failed.

The result of the full local suite is in the pull request.

## Bible

New 12.219.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | The Warden stands in his room in his own colors; the Storm Ledge's bands and the plaza's towers are still flat. |
| Bosses | 10 | 99 | His tells point at what will strike; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Gloamweaver, a flat grey shape in grey fog: a darker, solid body, lit eyes, legs parted from it by value.
- Danger zones still quiet: one hot danger color for the line, and a taller, pulsing glow.
- The Everbloom's heart, flat discs and spikes: paint it in parts, with `relined` and a row in `GUARDIANS`.
- The Wyrm's geyser tell still sends two dotted lines: give it water, through `TellStuff`.
- The Storm Ledge's smooth wavy bands and the plaza's rows of towers.
- The plaza's orange trestle and the Deep Roots' flat green scaffold.
