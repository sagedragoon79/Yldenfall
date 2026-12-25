# Pass 795: the painted guardians stand in their room's light

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the Warden's
colors) still waits on PR 870, and three guardian bases already wait for Sean. The next item is the pass 794 grade: Skyrend and
Snapcrown are "brighter and thicker lined than the hero", the roc "a pasted sticker against the storm", and the gale's column
of wind is a flat pale box.

## Fix

- **The room's light is cast on them.** `FoeLight.GUARDIANS` gives each painted guardian a key and a cast: every tone, the
  pale ones too, goes part of the way to the zone's own light. The roc is slate and dusk violet now, and still blue; the
  bloom is greener, and still rose. The hit flash and the tell replace this light, as they do for every foe.
- **Ink is for the contour.** Every line inside a figure is repainted in the deep tone of the paint it borders
  (`relined` in `tools/art/snapcrown_parts.py`), and so is the contour on its lit side. Snapcrown's petals, crown and bud
  came out as they were.
- **The gale is wind.** `Updraft` draws gusts that wind up the column, pale in front and faint behind, carrying grit and
  down. Its width, height and lift are unchanged.
- No PixelLab generations.
- Before and after: `shots/pass-795-in-the-light.png`, the old above and the new below. Judged in the dive's tell, the gale
  and the vine's tell.

## Tests

- `tests/test_guardian_light.gd`: the light on each guardian and the hue it keeps; no ink inside a figure; the gusts keep to
  the column and leave no stretch of it still.
- Mutation checks: no cast, the old body sheet, and the gusts' first spacing each failed their test. That spacing was a real
  fault in the first draft: it left a moving gap in the column.

The result of the full local suite is in the pull request.

## Bible

New 12.217, and the note in 12.216 that the gale was still a box. `CLAUDE.md` follows.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | The painted guardians share their rooms' light; the Storm Ledge's bands and the plaza's towers are still flat. |
| Bosses | 10 | 99 | The way up in the gale reads as wind; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The Everbloom's heart, flat discs and spikes: paint it in parts, with `relined` and a row in `GUARDIANS`.
- The Storm Ledge's smooth wavy bands and the plaza's rows of towers.
- Wall mass: fade the detail sooner, and add a few large pieces of its own to each zone.
- One reserved danger color for the ground marks, which now look like pickups.
