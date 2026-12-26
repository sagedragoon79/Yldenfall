# Pass 800: the Gloamweaver up close, and Snapcrown's vine in the grass

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue: what the pass 799 grade
found new. The hero covered the Gloamweaver's head, the glint fell on his cape, her body was fine scratches, her lanterns were flat
rectangles, and Snapcrown's floor vine was lost in the grass.

## Fix

- **She stands off.** She stalks no nearer than 44 px and rears back to that for a sweep, so her face and raised legs are clear of
  him. The sweep still reaches 66 px. No damage, time or reach changed.
- **The sweep's glint is over his head**, at the top of her raised legs.
- **Her body is four flat planes** with the long strands of silk over them, and the scratches between are gone.
- **Her lanterns are cages** with a flame and one soft glow each. In the sweep and the pounce's tell they move to where her pose can
  hold them, which moves a hitbox by up to 27 px while the pose lasts.
- **Snapcrown's vine is blood red** from coil to crack, on a dark bed, with pale thorns that grow through the tell.
- No PixelLab generations.
- Before and after: `shots/pass-800-gloamweaver-and-vine.png`, the old above and the new below.

## Tests

- `test_she_rears_back_off_him_and_her_face_is_clear`: both sides, phases 1 and 3; the sweep still strikes a hero who stands still.
- `test_her_lanterns_hang_from_her`: something of her is at the top of each moved lantern's cord.
- `test_the_widows_body_is_planes_and_not_scratches`: at most a third of neighboring dark pixels jump in value (half did).
- `test_the_vine_is_not_one_more_stem_in_the_grass`: the vine's hue, and the bed along the leaf and up a ledge.
- Mutation checks: no drawing back, the glint on her claws, the old stalking distance, a lantern left on nothing, a green vine, a bed
  longer than the runner, and the old sheet each failed.

The result of the full local suite is in the pull request.

## Bible

New 12.222. Section 8.3 says how near she stands.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A sweep and a vine can each be read at a glance. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | Her body and lanterns match the painted guardians; the Storm Ledge's bands and the plaza's towers are still flat. |
| Bosses | 10 | 99 | Her face shows in her sweep; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rooms as boxes with ruled ceilings and floors: the first defect of five grades running.
- The Storm Ledge's smooth wavy bands and clutter, and the plaza's rows of towers.
- The Drowned Warden: his foot beside his pillar has nothing under it, and his wave is stamped white curls on thin lines.
- Small foes and thorns in the platforms' colors (the Thicket Road, the Smelter).
- The Everbloom's heart, flat discs and spikes: paint it in parts, with `relined` and a row in `GUARDIANS`.
