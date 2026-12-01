# Pass 703: a deck's ends are its own

Date: 2026-12-01. No new notes from Sean. From the queue, the pass 700 grade's next item (pass 702's
Next): "platforms as floating rectangles in a grid (burrows, Tower foot, sky steps, veins)". The
PixelLab art loop stays gated on Sean (three guardian bases wait for his OK); no PixelLab
generations or Autosprite credits were spent.

## Audit

`workbench/catalog/rooms/tower__foot.jpg`, `heartwood__grub_burrows.jpg`, `spires__sky_steps.jpg` and
`evercrown__veins.jpg` at 4x. Each zone family already builds and holds its decks its own way
(12.153, 12.148, 12.165, 12.166), so the rig was not what read as a grid. The undersides were: every
truss, raft, slab and grown shelf was cut square at both ends on the cells' grid and was as deep at
its ends as in its middle, and the air's shade (12.129) cast a square dark box round each deck. A
shaft of them read as a stack of bars.

## What changed

Design bible 12.180 (new) and a note in 12.129; `scripts/world/plank_supports.gd`,
`scripts/world/room.gd`.

- **Each end has its own reach** (`PlankSupports.deck_ends`): 6, 12, 20 or 28 px, never the same at
  both ends of a deck, at most a third of it, picked from where the deck stands.
- **Girders and plate girders are haunched:** the web and flange rise `HAUNCH` (6 px) toward each end
  over its reach, a shallow fish belly; end plates, stiffeners, rivets, shadow and a hanger's stirrup
  (`deck_depth_at`) follow the foot.
- **Slabs are broken back:** each end's lower course steps in by 3 px and half its reach, and the
  upper course's corner at the longer end is broken off in two steps with a lit or dark broken face.
- **Rafts are lashed unevenly:** inner logs sit a pixel lower here and there, and a thinner outrigger
  log juts half past the longer end.
- **Grown shelves round off** into a lip at each end.
- **The shade follows:** a deck three cells wide or more casts from its end cells as a haunch does
  (12.136), so the dark under it falls off from its lower corners.

A first try used reaches of 4 to 16 px: at 1x the haunch was too short to see on the Tower's girders,
and the shade's square box still framed every deck. The longer reaches and the diagonal end cells read
as built girders, broken stone and rounded growth. Judged by eye at 1x and 4x in the four rooms.
Collision is untouched.

## Tests

New `test_plank_a_decks_ends_are_its_own` (`tests/test_plank_supports.gd`): the two reaches differ and
stay within a third; each family's underside is shallower at both ends than in its middle and not a
mirror; a girder is haunched at its face; a slab's longer end is broken; a raft's outrigger juts past
its end; no deck in the four named rooms is a box; and the shade under a deck's end is lighter than
under its middle. `test_plank_a_hung_run_is_a_deck`, `test_plank_a_grown_shelf_swells_underneath` and
`test_plank_a_room_takes_its_decks_chord_in_stirrups` now measure past the haunch and lip. Mutation
check: with `deck_ends` returning zero reaches and the end cells cast as solids, the new test fails.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Decks read as built, broken or grown, not grid bars. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

From the pass 700 grade in its order: stair-stepped border edges (canopy bridge) and the source
hall's noisy brick; then no focal or rim light (Tower foot, veins, flooded hall). Pass 705 is the next
independent grade. Still open: a dark wedge across the flooded hall's dais under the chest.
