# Pass 875: thorns make the Heart's shell, and the Warden's warning is water

**Why this pass.** No note from Sean, here or on the remote workbench. First on the pass 874 grade's list is the Heart's body, which waits for Sean's pick. Second and third need no OK: the Heart's shell is "a hard polygon with clip-art teeth", and the Warden's wave outlines are one stamp, "hooks or tusks, not water".

## Audit

| Warning | Before |
| --- | --- |
| The Heart's burst, and a crystal seed's | Straight faces from corner to corner, a row of like triangles hung inside, and a ring of thin gold needles |
| The Warden's wave | The same gold curl four times, open inside, so nothing said water or which way it runs |

## Fix

- **The Heart's edge is made by thorns of earth**, each with its own length, lean and thickness. Between them the edge is torn, and still closed.
- **Light runs out along the thorns** and reaches their points as the shell goes off.
- **The Warden's warning is a wave of dark water** with gold on its foam only.
- **A row of them goes from the swell to the fall**, in six drawings, so it shows which way the blow runs.

No damage, reach, tell or timing changed. Before (left) and after: `shots/pass-875-thorns-and-water.png`.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_warden_arena.gd`: `test_the_waves_warnings_run_from_its_swell_to_its_fall`, in place of the torn foam test.
- Changed to the new rule: three tests of the wave's warning, and four of the Heart's shell.
- Mutation checks: an edge that bites in 6 px, thorns of one length, one drawing for every wave, and bright water. Each fails its test.

The result of the local suite is in the pull request.

## Bible

New 12.300. 12.288, 12.289 and 12.299 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A row of warnings shows which way the blow runs. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The cracked king's dark glass and robe sink into the rubble behind him: clear it (`kings_hall.py`, `FALLEN`).
- The sword's arc is the same smooth blue in every zone: a broken trailing edge and a hot core (`slashgen.py`).
- The ruled lines left under Thane Vorrund's leap, the avatar's drive and the Likeness's heavy blow: `TellMark.split_parts`.
- The Thorn Yard, "a flat box room": break the rectangle, one large landmark, a shaft of light.
