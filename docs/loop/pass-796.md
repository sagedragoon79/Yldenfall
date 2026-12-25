# Pass 796: a mark is made of the guardian that makes it

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the Warden's
colors) still waits on PR 870, and three guardian bases already wait for Sean. The next item is the pass 795 grade, and the
newest thing in it: "every guardian's tell is the same dotted signs and floor bracket, like debug markers".

## Fix

- **Each guardian's mark is dressed in its own matter**, by the new `TellStuff` (`scripts/bosses/tell_stuff.gd`). Crystal
  splits the floor for Thane Vorrund, the avatar and the heart; feathers fall ahead of Skyrend; silk is let down for the
  Gloamweaver; the Likeness throws slivers of mirror; crests run along the Warden's wave; stones jump for Durgan, the
  Foreman and a falling rock; sap wells and drips for Gnarlmaw.
- **It grows** out of the ground through the tell, and stands whole before the blow lands.
- **The line of light stays**, exactly as wide as the blow. No mark's place, width or timing changed, and nothing at its
  ends or between them stands outside it.
- The dashed drop lines under Gnarlmaw's plunge and the falling rocks are sap and grit now.
- In `thane_vorrund.gd` only the two functions that draw his marks and their comments changed, outside every hunk of PR 870.
- No PixelLab generations.
- Before and after: `shots/pass-796-marks.png`, the old above and the new below. Judged in twelve tells. The first draft's
  pieces were too small to carry weight, and its stones looked like potatoes; both were redrawn.

## Tests

- `tests/test_tell_stuff.gd`: nothing outside the blow's width or higher than the shin between its ends; which guardian wears
  what, and no two alike; the growth; every painted piece whole. It found the mirror's slivers sunk in the floor in the
  tell's first frame.
- `test_a_guardians_mark_is_light_with_a_falloff_not_a_box` follows: the ends may be `TellStuff`'s.
- Mutation checks: ends that stick out, no growth, and Skyrend in crystal each failed their test.

The result of the full local suite is in the pull request.

## Bible

New 12.218, and a pointer to it in 8.0's rule of passes 759 and 760.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged; the town streets are still long, level corridors. |
| Art cohesion | 15 | 98 | The marks belong to their guardians; the Storm Ledge's bands and the plaza's towers are still flat. |
| Bosses | 10 | 99 | Each tell says whose blow it is; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The Everbloom's heart, flat discs and spikes: paint it in parts, with `relined` and a row in `GUARDIANS`.
- The Storm Ledge's smooth wavy bands and the plaza's rows of towers.
- The plaza's orange trestle and the Deep Roots' flat green scaffold, cruder than what stands beside them.
- Wall mass: fade the detail sooner, and add a few large pieces of its own to each zone.
