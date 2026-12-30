# Pass 845: the storm breaks behind the Fallen Bridge

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 844 grade names the Fallen Bridge the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The sky | wine-brown from top to foot, at the value of the spires and islands before it |
| The zone's light | Hearthroot's warm haze, grade and shafts, in a storm |
| Lightning | a thin pink wash over the whole backdrop, landmarks and all |
| The play space | nine stones and no landmark |
| Skyrend's dive pose | both wings folded alike, in one lump with the shoulder and the leg |

## Fix

- **One long pale, cold break** lies along the horizon behind the whole zone, under dark cloud. The spires stand dark on it, and the islands darker.
- **The Spires are cold**: haze, grade and shafts. Warm light is the lamps' and Carillon's windows' alone.
- **A stroke flares the break**, and nothing nearer, in the same beat as it rims the wet stone.
- **The Bridge Bearer** stands in the middle of the bridge: a colossal elf of stone with a broken end of the span on each palm. The room's tablet names it.
- **The islands hang to either side of it.** The Storm Ledge's islands moved too, so the two rooms still differ.
- **Skyrend's far wing stands up ahead of the near one** in the dive's tell, with sky between them.

No timing, reach or damage changed. Skyrend's design is the one it had, so no new base waits on Sean.

PixelLab: 25 generations expected for one picture, kept at the first try (subscription, no credits). The first draft gave the backdrop a lightning clock of its own; it follows the one the rain has had since pass 631.

Before (above) and after, in a stroke: `shots/pass-845-fallen-bridge.png`.

## Tests

- New: `test_the_fallen_bridge_has_its_bearer`, `test_a_far_bolt_lights_the_storm_and_nothing_nearer`, `test_the_spires_stand_against_a_break_in_the_storm`, and `test_the_shipped_bearer_is_fresh_and_stands_under_the_play_plane`.
- Changed: the dive tell's test now asks for sky between the two wings.
- Restated, because the sky is meant to have a lit place now: the far sky's average (under 0.25, was 0.15) and brightest pixel (0.75, was 0.6), and the far bolt's core (under the break's value, was 0.5). The storm over the break is held to the old average.
- Restated: the Spires share the Tower's grade, not Hearthroot's.
- Removed: three checks on the old pink wash, which is gone.
- Mutation checks: the break shut, a warm break, pale islands, the island in its old place, the flare on the wrong layer, and the old wings each fail. The Bearer with light all over it fails only the freshness check.

- The suite's first run caught one real fault: under the cold light Skyrend's blue was louder than 12.217 allows. Its saturation key went from 0.85 to 0.8.

The result of the local suite is in the pull request.

## Bible

New 12.268; pointers from 12.5, 12.9, 12.71, 12.101, 12.107, 12.197, 12.228 and 12.267. `CLAUDE.md`, `levels/README.md`, `docs/art/zone-prompts.json` and `docs/art/guardian-briefs.json` follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Fallen Bridge has its landmark. |
| Art cohesion | 15 | 98 | The Spires have a value plan; the Threshold's and Vorrhallow's backdrops don't yet. |
| Bosses | 10 | 99 | Skyrend's dive pose reads as two wings. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Threshold's and Vorrhallow's backdrops, cruder than what stands before them.
- Hits with force: the slash behind the foe's outline, sparks thrown away from the body.
- Brick borders: near-black within two tiles of the edge, the steps broken by large painted forms.
- The Warden cut off at the pier: foam, a shadow and a reflection at his waist.
- Busts for everyone who talks, in the dialogue box.
