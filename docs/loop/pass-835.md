# Pass 835: a small foe is lit from over it

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the grades of passes 833 and 834 both name small foes sunk in the scene, second in each.

## Audit

| What | Before |
| --- | --- |
| A foe's body | one even value from helm to boot: the fill (12.89) raised all of it alike |
| At 1x | an even patch, read as scenery: the Evercrown's knights, the Smelter's worker |
| A rim light | asked for by the grade, and Sean's call (12.5): not done |

## Fix

- **Light from over it**: a foe's own paint is raised toward its head and lowered at its feet, by its height (`FoeLight.OVER_TOP`, `OVER_FEET`).
- **An outline stays black** and a light does not burn out.
- **The Boughs take a fifth of it**: the air is pale there, and a foe reads dark on light.
- **Guardians take none.**

Changed by eye: the first try (75% and 25%) washed the pale Rot Dwarf and lost the knights' boots.

PixelLab: nothing spent.

Before and after: `shots/pass-835-small-foes.png`.

## Tests

- New: `test_a_small_foe_is_lit_from_over_it`. It caught a fault while this was built: guardians were lit too, because they join the `boss` group after `Enemy._ready`.
- Changed: two tests in `test_foe_light.gd` ask for the hornet's material at its own height.
- Mutation checks: the light measured from the wrong place on a flying foe, a guardian lit, the Boughs lit in full, too weak a light, and lights left to burn out each fail the new test. The last one passed at first, so its check was tightened.

The result of the local suite is in the pull request.

## Bible

New 12.258 (12.254 to 12.257 are taken by open pull requests).

## Not done here

- The grade also asked for one accent color on each foe and a darker backdrop behind their paths. Neither is changed.
- `Enemy._ready` still asks `is_in_group("boss")` before corrupting a foe and before adding a contact shadow, and no guardian is in the group yet at that point. Look at both in a pass of their own.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A foe is easier to pick out; no number of a fight changed. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Foes have volume in the room's light; the Evercrown's ridge still has flat spikes. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The platforms' boards: a sagging, broken edge, and a cap where a support meets its board.
- Attacks lack staging: larger smears, one bold danger color on the ground.
- The plaza: full-size house fronts, and one clear answer to sky or cavern.
- The Evercrown's ridge: two depth layers of petal and root forms.
- The Heartwood's and the Haar's walls, one large drawing each.
- The Everbloom avatar's base, for Sean's approval.
