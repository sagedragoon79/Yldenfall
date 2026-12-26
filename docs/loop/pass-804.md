# Pass 804: a small foe has one lit side

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defect of the
pass 803 grade: small foes lack presence (the hounds, the bee, the cart rider, the beetle).

## Fix

- **One light on each of the four sheets** (`planes` in the importer): the top rises in two flat steps, the underside sinks in two,
  and fine detail is calmed. Joints, seams, faces, eyes and accents stay as painted.
- **The room's light leaves it there** (`FoeLight.OWN_LIGHT`). The fill and the cast's key took the new shape away again at first,
  and turned the hound's brass to cream.
- **The Thunder Beetle's discharge is forked lightning.** It was a closed zigzag line, the "debug outline" the same grade saw in
  the Fallen Bridge. Its reach, damage and time are unchanged.
- Tried and dropped: a full smoothing filter (it melted faces and joints), and the same light on five more small foes (little gained).
- No PixelLab generations.
- Before and after: `shots/pass-804-small-foes.png`, the old on the left and the new on the right, the discharge below.

## Tests

- `test_a_small_foe_has_one_lit_side` and `test_the_beetles_discharge_is_bolts_and_not_an_outline`, both new.
- Changed with the rule: the four are exempt from the cast's key, so the key test's two examples are the Iron Dwarf and the Blinkhop
  now, and the accent test compares mid tones only for foes that take the whole fill. It also
  asks half the lift in value of the four (0.04): their brass and gold are already lit on the sheet, and the hound measured 0.07.
- Mutation checks: the four old sheets, the whole fill in the shader, the whole fill for the hound, and bolts drawn past their reach each failed.

The result of the full local suite is in the pull request.

## Bible

New 12.226. The enemy style guide has the rule under Rendering.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Four small foes read by one light; the beetle's discharge shows what it is. |
| World and level design | 15 | 98 | Unchanged; Polesend and the arenas are still level. |
| Art cohesion | 15 | 98 | The wall's field is still one repeated tile. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | No cost per frame outside a discharge. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The wall's field and the vaults' steps: stones of several tiles, arch ribs along a vault's side, rubble or roots over the contour.
- The Smelter's spikes: pale strips that look like trim.
- The Vorrhallow wall crystals, chunkier than Thane Vorrund's: redraw them at his density.
- Polesend and Skyrend's roof: large areas with nothing in them.
- Guardians' arenas that look like ordinary corridors (Thane Vorrund's, the Drowned Warden's).
