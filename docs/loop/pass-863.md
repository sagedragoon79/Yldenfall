# Pass 863: the wave's warning takes the wave's own shape

**Why this pass.** No note from Sean, here or on the remote workbench. The pass 862 grade's first defect: the Drowned Warden's gold crest "looks like lightning" running through the hero, its barbs don't say which way at 1x, and the gold line underwater reads as a second one. Four passes tuned that strip, so this one changes its form.

## Audit

| What a player needs | Before |
| --- | --- |
| To tell what is coming | one long jagged line, which could be lightning or a wire |
| Which way it goes | barbs 17 art pixels long, lost at 1x |
| How deep to dive | the same jagged line again, upside down |

## Fix

- **Outlines of the wave.** Still gold outlines, cut from the wave's own drawing, stand along the run, one on every stretch it will climb. They are as high as the wave and face the way it will go.
- **Time.** All of an outline is there from the first frame. A brighter gold climbs it from the foot to the lip.
- **Less beside it.** The dive line is even, still dashes, and the foam on the ground swells less.

Height, run, damage, reach and timing are the same.

Three forms were compared on one frame: a thin line (scrollwork), a brush's line with two broken strokes inside (kept), and the same over a gold wash (tinted glass).

Before (left) and after (right), and the second wave's outlines with a real wave among them (bottom): `shots/pass-863-warden-outlines.png`.

## PixelLab

Nothing spent.

## Tests

- `tests/test_warden_arena.gd`: two new tests, `test_the_waves_warning_is_the_waves_own_outline` and `test_the_waves_outlines_stand_still_where_it_will_run`. Three are rewritten for the new form: behind the hero, never taken for the wave, and gold. The tests of the old strip's height, slant and barbs went with the strip.
- Mutation checks: outlines laid backward, outlines that drift, and outlines filled with pale water. Each failed the tests written for it.

The result of the local suite is in the pull request.

## Bible

New 12.288; 8.10, 12.231, 12.285 and 12.287 point to it. The Warden's guardian brief says what the tell looks like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The wave's warning is the wave's own shape. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- The Heart's burst has no clock and could pass for a shield: fill it from the core outward, and crack the ground at its limit.
- Struck foes: the Boughs' knight is the bark's color, and its spear merges with the splinters.
- Spikes drawn as thin gray combs in every zone.
