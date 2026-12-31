# Pass 857: the Heart's light is painted, and only a blow is bright

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 856 grade names the Heart's fight the weakest frame. Its body waits for Sean's pick of the core's base, so this pass takes its effects.

## Audit

| What | Before |
| --- | --- |
| The "beams" of the grade | not beams: the springs' freed lights, two see-through bars under two flat discs, and harmless |
| The burst's tell | a one-pixel ring, and the body blanked white every other sixteenth of a second |
| The burst itself | nothing was drawn |
| The seeds | a flickering diamond in a one-pixel ring |
| The wave | flat triangles, each on a pale disc, under a red arc |

## Fix

- **The lights hang in painted buds**, withered until freed, then open, with the light spilling out in threads that are nearly gone at the hero's height.
- **They stand back while a blow is coming**, and are never as bright as one.
- **The burst is a shell of glass** exactly as wide as it blasts. Splinters freeze inward from it through the tell, then a hollow, torn front runs out to the edge. The body stays visible and no longer blinks.
- **The seeds wear the same shell**, small, round a cut stone.
- **The spikes are cut glass**, each with its own lean, and the discs are gone.

No damage, reach, tell or timing changed. Before (top) and after: `shots/pass-857-heart.png`.

The first version of the burst opened with a white flash. Hit-stop holds that frame, so it was a white ball over the Heart again, and it was cut.

## PixelLab

50 generations, from the subscription: the six buds, twice. The first take ran off the canvas's sides, and a narrower blockout kept them whole.

## Tests

- New in `tests/test_heart_arena.gd`: `test_the_burst_is_seen_as_far_as_it_blasts_and_when`, `test_a_seed_wears_the_same_shell_and_takes_it_along`, `test_a_freed_light_opens_its_bud_and_stands_back_from_a_blow`, `test_the_hearts_light_is_painted_on_the_sprites_grain` and `test_a_spike_is_drawn_no_bigger_than_it_stabs`.
- New in `tools/art/test_tilegen.py`: `test_the_springs_buds_are_whole_and_fresh`.
- Mutation checks: a shell wider than the blast, a seed's shell that goes off early, a light that never stands back, a light as bright as a blow, a spike wider than it stabs, and a bud cut at its side. Each failed its own test.

The result of the local suite is in the pull request.

## Bible

New 12.282; 8.9's phase 3 points to it. The guardian brief for the heart says what its tells look like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The last fight's light is painted. The Heart's body and the Tree's root still aren't. |
| Bosses | 10 | 99 | The last burst is seen to go off. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- Foes lost in their rooms (the Threshold, the Flooded Hall, the Boughs): a darker backdrop behind the walking lane.
- The hit's burst in the foe's own color: cool or white sparks where the foe is amber, a burst by what was struck.
- Backdrops in coarser pixels than the sprites (the Flooded Hall, the kennels, the Warden's well).
- The storm's bolt over the Roost (`StormStrike`) is still plain lines and circles.
