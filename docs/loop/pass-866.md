# Pass 866: what is about to hurt is one gold, in outline

**Why this pass.** No note from Sean, here or on the remote workbench. The first two defects on the pass 865 grade's list are the Heart's body and its burst, which wait for his pick of the core's base. The third and fourth need no approval: the king's gold figure covers the hero and blends into the throne, and the Flooded Hall's caster marks the floor with pink crystals that look like the room's own spikes. Two grades in a row also asked for one rule of shape and brightness for "about to hurt".

## Audit

| Mark | Before |
| --- | --- |
| The Crystal Dwarf's spikes to come | solid pink tips 10 px tall, for spikes that come 26 px tall. They went out as the fist came down, before the spikes came. |
| The cracked king's burst | a pink line with short pink shards |
| The avatar's rain and the Heart's wave | slivers of pale light 6 px tall |
| The avatar's drive and the Likeness's heavy blow | a cyan line and a pink line, in halls of cyan and pink crystal |
| Thane Vorrund's landing | four golds over the throne's gold, with the hero in the middle |

## Fix

- **The rule is in the bible** (12.291): the tell's gold, the blow's own outline at full size, and light that climbs as the time runs. Where blows come in a row, the first to come lights first.
- **Every stillglass spike is told as an empty gold spike** at its full height, and keeps that outline until it stabs.
- **The ground lines** of the king, the avatar, and the Likeness are gold.
- **The king who will land is a dark shadow of himself with a gold edge.** The hero stands clear in front of it.

Damage, reach, tells, and timing are the same. Before (top) and after: `shots/pass-866-one-gold.png`.

Three insides were compared for the king's figure: almost nothing (a tangle over the throne), one flat dark tone with every slit closed (a torn blob), and his own drawing in four dark tones (kept).

Not yet held to the rule: the core's beam and the Heart's burst, which wait for their bodies, and Thane Vorrund's rising shards and Skyrend's stoop, which keep their own light.

## PixelLab

Nothing spent.

## Tests

- New in `tests/test_tell_glint.gd`: `test_a_spike_to_come_is_an_empty_gold_line_as_tall_as_the_spike` and `test_no_mark_in_the_glass_halls_is_the_color_of_glass`. They replace the test of the old pink tips.
- New in `tests/test_foe_glow.gd`: `test_the_dwarfs_spikes_light_in_the_order_they_come`.
- Mutation checks: a light that never climbs, an outline half as tall, a filled spike, spikes that drop their mark as the fist lands, a light that starts over, and a pink ground line. Each fails its own test. The fourth first slipped through, because the test's dwarf had room for one spike only. The test now needs a line of at least three.

The result of the local suite is in the pull request.

## Bible

New 12.291, which 7, 8.7, 12.144, 12.169, and 12.290 point to. The guardian briefs of Thane Vorrund and the avatar say what their marks look like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | One rule tells what is about to hurt. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The king's landing no longer hides the hero. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- Foes vanish in the Threshold: a darker backdrop behind the walkway.
- The Heart's room: rectangular seams and a ruler-straight black line in the ceiling.
- The Veins: platforms, trunk, and backdrop in one value.
