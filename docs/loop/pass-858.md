# Pass 858: a hit throws what it struck

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 857 grade's weakest frame is the Heart's body, which waits for his pick of the core's base. Its next defect that needs no approval, named by three grades running, is that a hit's sparks and chips share the struck foe's color and hide it.

## Audit

| What | Before |
| --- | --- |
| The burst | one torn amber spike for every foe, whatever it is made of |
| The chips | the foe's own colors, always the same kite |
| Foes painted in the burst's own hues | 15 of the 33 with a sheet, the bark knight, iron dwarf and brass hound among them |

## Fix

- **Every foe is made of something** (`scripts/fx/hit_stuff.gd`): soft, metal, wood, stone or glass.
- **The burst and the chips are cut from it:** sparks, splinters, lumps, shards, or the torn spike as before.
- **A foe painted warm throws cold force:** silver, or pale sapwood off bark. It is measured from the foe's sheet.

No damage, reach, timing, knockback or hit-stop changed. `shots/pass-858-hit-materials.png` shows before (top), after (middle), and three more foes.

The first try gave bark silver splinters, which read as icicles, and metal four sparks from one root, which ran together into one white blade.

## PixelLab

Nothing spent.

## Tests

- New `tests/test_hit_stuff.gd`: `test_every_foe_is_made_of_something` (a new foe without a material fails it), `test_the_pieces_fill_and_keep_to_the_burst`, `test_a_warm_foe_throws_cold_force` and `test_a_blows_chips_are_cut_from_the_foe`.
- Mutation checks: a foe with no material, a guardian's piece on its own, a spark past the burst, two kinds with one look, a warm foe with amber force, a warm spray, plain chips, and a lower threshold. Each failed its own test.

The result of the local suite is in the pull request.

## Bible

New 12.283, which narrows 12.261's "force is amber"; 6.7 and 12.280 point to it.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | A hit says what it struck. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | Guardians throw their own material too. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- Tells that don't show the danger area, the Drowned Warden's wave first: water drawn back along the path it will run.
- Foes lost in their rooms (the Threshold, the Flooded Hall): a darker backdrop behind the walking lane.
- Backdrops in coarser pixels than the sprites (the Flooded Hall, the kennels, the Warden's well).
- The storm's bolt over the Roost (`StormStrike`) is still plain lines and circles.
