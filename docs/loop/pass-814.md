# Pass 814: every Evercrown foe wears its own stillglass

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue: the pass 812 and 813 grades both named
the Evercrown's foes, which "all wear one cyan crystal that reads before the creature".

## Audit

| What | Before |
| --- | --- |
| Shape | the same three shards, two veins and one eye on every species, sized to the hitbox |
| Place | on top of the body, up to 0.85 of its height |
| Light | a disc round each shard and one round the eye |
| Movement | fixed to the hitbox, so it floated when the body leaned, crouched or fell |
| Body | a violet multiply that took a quarter of its green, in a dark hall |

## Fix

- **A growth for each of the 14 species**, painted at the foe's own grain: a split shoulder, a broken helm, a crown of thorns, a glass sting, a
  row of spines, and so on (bible 12.236).
- **Behind the body**, over its keyline. Only thin veins and a faint cast light lie on the paint. The discs and the shared eye are gone.
- **It follows the body** in every frame: the painter tracks the patch round each root, with a turn. Three of the Crystal Dwarf's clips and
  two of the Storm Harpy's are set by hand, where the part turns away or leaves the frame.
- **A lighter violet cast.**
- **Changed by eye**: the first glass was too small to notice at 1x. Then the keyline hid its roots, so it seemed to float. Then the violet cast
  turned it periwinkle.
- **Not done**: the rim light the grade asked for. Rim light on figures is Sean's call (bible 12.5).
- No PixelLab generations. New painter: `tools/art/glassgen.py`.
- Before and after: `shots/pass-814-evercrown-glass.png`.

## Tests

- `tests/test_enemies.gd`: three new tests replace the one that held the old shards. Every species in the zone has its own growth, small beside
  the body and unlike the others; it is rooted in the body in every living frame; and it turns, fades, beats and breaks up with the foe.
- Mutation checks: glass that ignores facing, glass that outlives the body, glass shifted off it and glass that covers it each fail a test.

The result of the full local suite is in the pull request.

## Bible

New 12.236. 8.9 points to it. The enemy style guide's corruption rule is updated.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged in play; the Evercrown's foes can be told apart. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The glass is in the foes' own grain; rooms are still boxes with borders of one width. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Two textured rectangles a foe, for some 20 shapes before. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Rooms as boxes with straight slabs and borders of one width: vary floor height and wall thickness, break long edges with large drawn pieces.
- The Thicket Road's brown foe, lost in the soil, and its backdrop's branches, as strong as the platforms.
- Hits share one small spark with no recoil.
- The Boughs' backdrop, the Wellspring's flat rectangles and the Roost's hard-edged clouds and rocks.
