# Pass 785: the Clockwork Alpha's base, and a plank carried the way its zone builds

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) still waits on PR 870. The Alpha is the next guardian in the art order, and two bases were waiting.
The trestles are what was left of the pass 780 grade's "same rope-hung trays and trestles in every zone".

## The Alpha's base

- Two PixelLab views at 208 px, both kept on the first take: side on, in his own pup's style, and three-quarter,
  anchored on the side view. 12 generations, no credits.
- `tools/art/alpha_base.py` finishes them through the Matriarch's steps. The grey-fleck cleaner is off for him, since
  his steel is grey, and three paws come down a pixel to the fourth's line.
- For approval: `shots/clockwork-alpha-base-for-approval.png`. No animation, turns included, until Sean says yes.
- Three bases now wait (the Matriarch, the Captain, the Alpha), so no more until Sean answers.
- To settle with the animation: he stands about 78 px in the world to the top of his key and 83 long, so his hitbox
  will have to grow. The key turns, so it should be a sprite of its own, cut off the base.

## Fix: one trestle under every plank

- The posts, frames, decks and hangers differ by zone, but the plank tile did not: eight zones and the gym had the same
  row of splayed legs, recolored. Each of the eight now has an underside of its own (`tilegen.UNDER`).
- The first Sunken Spring drips and Tower gussets came to points and read as spikes. They are cut blunt, and a test
  holds that.
- Before and after: `shots/pass-785-undersides.png`. Collision is untouched.

## Tests

- `test_every_zone_carries_its_plank_its_own_way`, `test_no_stone_iron_or_lime_underside_ends_in_a_point` and
  `test_the_shipped_planks_are_the_painted_ones`, in `tools/art/test_tilegen.py`.
- Mutation checks: the Haar given the trestle back failed the first and the third; a point put on the Tower's gusset
  failed the second.

## Bible

New 12.207. The enemy style guide has the Alpha's palette and the rule for metal figures.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Planks belong to their zones; the backdrops still read as flat shapes. |
| Bosses | 10 | 99 | Unchanged; three guardians' bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The top defects of the pass 785 grade.
- No more guardian bases until Sean answers on the three that wait.
