# Pass 865: Thane Vorrund's leap shows who comes down, and where

**Why this pass.** No note from Sean, here or on the remote workbench. The Heart's body, first on the pass 864 grade's list, waits for his pick of the core's base. Next on it that needs no approval: the king's leap tell "reads as an axe blow plus pale shards on the ledge, and not which comes first".

## Audit

| What a player needs | Before |
| --- | --- |
| To know it is a leap | the axe held high over a bent king, which is the chop's picture, and the rear of a wind-up drew him taller as he sank |
| To know what comes down | a line of crystal on the ground |
| To know by which way | splinters flying almost flat at chest height, when the leap goes 73 px over that line |
| To see how soon | the light on the axe alone |

## Fix

- **He coils**: hips by his heels, crown low, the axe hauled back behind him at his hip, in both phases. He isn't reared for this tell.
- **He stands in gold where he will land**, axe and all, seen through, from the first frame. The crystal line under him still says how far the slam reaches.
- **Gold dashes trace the curve he flies**, in place of the splinters.
- **One clock**: the light runs along the curve and climbs the figure, and both are whole as he goes.

Damage, reach, tell, flight, and timing are the same. Before (top) and after: `shots/pass-865-thane-leap.png`.

## PixelLab

44 generations, from the subscription (3,389 to 3,345 left). Four takes of the crouch, edited from the approved base's poses, at 9 each, and four clips from standing into it at 2 each. One pose and its clip are kept for each king; the king's clip joins frames of two takes, with one painted streak cut off the blade.

## Tests

- New in `tests/test_vorrund_arena.gd`: `test_the_leap_shows_him_where_he_lands_and_the_way_he_flies`. `test_the_leaps_axe_stands_clear_of_him_and_kindles` now holds the coil: the blade behind him and under his crown's height, and the whole pose lower than his walk and his chop.
- New in `tools/art/test_tilegen.py`: `test_the_shipped_landing_of_the_thane_is_fresh`.
- Mutation checks: a flatter curve, a light that never climbs, a reared crouch, a figure that follows the hero in the air, and one that stays after he lands. Each fails its own test.

The result of the local suite is in the pull request.

## Bible

New 12.290, which 8.7 and 12.252 point to. The king's guardian brief says what the tell looks like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Heart's body and the Tree's root still aren't painted. |
| Bosses | 10 | 99 | The leap is no longer taken for a chop. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's and the Heart's bodies, once Sean picks a base, and the Tree's root (`TreeRoot`) with them.
- Small gray foes vanish in the Threshold and the Flooded Hall: a darker backdrop behind the walkway.
- One rule of shape and brightness for "about to hurt", held to by every guardian's tell.
- Decorative cyan and magenta crystal near fights, toned down.
