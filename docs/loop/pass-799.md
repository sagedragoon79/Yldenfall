# Pass 799: the hero is never lost among the Gloamweaver's legs

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue: the pass 798 grade's top
defect was the hero lost among her legs in the sweep, and its seventh was that she has no clear front when she hangs.

## Fix

- **She stands behind the hero.** Her layer is -1, as Gnarlmaw's and the Drowned Warden's are.
- **A struck guardian stays behind him.** A blow raised any foe over the swing, so these three jumped in front of the hero at every
  hit he landed. One line in `Enemy` now leaves a foe that stands behind him where it is.
- **The glint is over them both.** Her claws come down behind him, so the glint has a layer of its own, over him and over the fog.
- **Her lanterns are blue-green**, and so is the light they lay on the fog and the stone. The room's lamps stay yellow.
- **Her face is the palest thing on her**: her legs are a little dimmer, and the bone about her eyes is lighter.
- **Hanging, her lanterns hang straight down.** They were drawn upside down with her. The third hangs 14 px lower, clear of her head.
  That moves one hitbox, toward the hero. No damage, time or reach changed.
- No PixelLab generations.
- Before and after: `shots/pass-799-gloamweaver.png`, the old above and the new below.

## Tests

- `test_the_hero_is_never_lost_among_her_legs`: behind him at rest, struck and after; the glint over him and the fog, and gone with the tell.
- `test_her_souls_burn_cold_beside_the_rooms_lamps`: every one of hers is a cold light, no lamp of the chapel's is, and a broken one goes out.
- `test_she_hangs_upside_down_and_her_face_is_clear` now looks at her hanging too.
- `test_the_widow_is_dark_with_bone_legs_and_lit_eyes` now holds her face paler than her legs.
- Mutation checks: raised when struck, drawn at the hero's layer, warm lanterns, and no extra cord each failed.

The result of the full local suite is in the pull request.

## Bible

New 12.221. Section 8.3 says what color her lanterns are.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | The hero stays in sight at arm's length from three guardians. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | Her lanterns are her own; the Storm Ledge's bands and the plaza's towers are still flat. |
| Bosses | 10 | 99 | Her sweep can be read under her legs; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden: his foot beside his pillar has nothing under it, and his wave is stamped white curls on thin lines.
- Rooms as flat corridors with ruled ceilings, and bark and brick in bands.
- The Storm Ledge's smooth wavy bands and clutter, and the plaza's rows of towers.
- Small foes and thorns in the platforms' colors (the Thicket Road).
- The Everbloom's heart, flat discs and spikes: paint it in parts, with `relined` and a row in `GUARDIANS`.
- When the Gloamweaver raises her front legs, the lantern that hangs from them stays where it was, on nothing.
