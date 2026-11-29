# Pass 688: a Spires deck floats on a keel

Date: 2026-11-29. No new notes from Sean. From the queue, first item: the pass 685 grade (5.4/10)
named "the rope-hung triangle platform repeated across zones, ropes into empty air (sky steps,
veins)". The PixelLab art loop stays gated on Sean (three guardian bases wait for his OK); no
PixelLab generations or Autosprite credits were spent.

## Audit

`workbench/catalog/rooms/spires__sky_steps.jpg`: four decks in one frame, each on the Spires' ring
bridle (12.148), and from each ring one rope rising off the top of the frame into the storm sky.
Read against `levels/spires/sky_steps.room`, those ropes are anchored, but 10 to 15 tiles up (the
deck at row 28 on the deck at row 13, the deck at row 32 on the vault at row 10), so no frame
shows what holds them. The rig differs by zone since pass 671, but in the Spires a rope into open
sky is the wrong idea: the Spires' stones float in their story (12.82, "Its stones still float"),
and the backdrop's islands hang on keels of rock.

`evercrown__veins.jpg`: the sinew knots are the same kind of triangle, their strands rising into the
shaft's dark. That is left for a later pass (see Next).

## What changed

Design bible 12.165 (new; 12.148's ring line points to it); `scripts/world/plank_supports.gd`,
`scripts/world/room.gd`.

- **The Spires' decks float** (`PlankSupports.float_keels`, `float` in the Spires' look). A Spires
  run held by nothing but its own hangers (no post, no wall brace) rides on a keel of the islands'
  rock under its slab, planned by `StoneKeel.keel_for`, the floating stones' own keel. Its hangers
  and bridle are dropped. The keel is drawn behind the slab, starts at the run's cell foot, stays in
  open air and ends 2 px above whatever is below.
- A Spires run that also stands on a post or a wall brace keeps its hanger; every other zone still
  hangs its decks on its own rig.

Judged by eye at 1x and 4x: in `spires/sky_steps` all six decks float on spurred keels beside the
backdrop's islands, and no rope rises in the room; the board, the dressed slab and the keel read as
three layers. `spires/roost`, `spires/spire_stair`, `spires/broken_shrine` and the Spires hub look
right; the spire stair's top deck keeps one rope, because its other end stands on a post.

## Tests

New `test_plank_a_spires_deck_floats_on_a_keel` (`tests/test_plank_supports.gd`): a hung Spires run
has no hangers or bridle, one keel under its own cells from its cell foot, and keeps its slab; a
Spires run on posts stands on them; only the Spires float; the sky steps have no hanger, no bridle,
at least six keels, and no keel pixel in a solid or plank cell.
`test_plank_a_room_builds_its_supports_behind_the_tiles` used a Spires room to show a hung run; it
now uses the Haar's (rope).

Mutation check: with `float` taken off the Spires' look, six checks fail.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 41,466 checks passed, 0 failed. CI green (test and mix).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The Spires' decks float as the zone's stones and islands do. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

The same grade item in the veins: the Evercrown's sinew knots rise into the shaft's dark (grow the
shelves from the bloom stalk or the walls instead). Then the flooded hall's dark foreground, grey
foe and water band. Pass 690 is the next independent grade.
