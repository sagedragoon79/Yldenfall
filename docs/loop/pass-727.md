# Pass 727: a falling rock is marked wherever a hero can stand under it

Date: 2026-12-14. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on to the
Foreman. No PixelLab generations or Autosprite credits were spent: his sheet is unchanged.

## Audit

Pass 709 played the ledges, the charge, the pound, the boulder and the opening, and fixed the
opening. It did not look at the rocks a crash shakes loose, and the second round's two
questions had not been asked yet. Pass 726's question is about them: is a mark on the ground
as wide as what lands, from the first frame.

- **The rockfall's tell could not be seen.** A picture of the hall 0.4 s into the 0.7 s tell,
  with three rocks about to fall, shows one tan speck. The tell was three 1 px specks of grit
  and a shadow at 25% to 55% black on a dark floor.
- **The mark was narrower than the rock.** The shadow grew from 8 to 20 px across; the rock is
  14 px from the first frame to the last.
- **A hero on a ledge had his mark beneath him.** The shadow was drawn on the floor alone. The
  ledge is where the fight sends him for a charge, the charge ends in the crash, and the crash
  hangs one rock over him. It comes through the planks onto his head.
- **The dodge itself held.** The rock strikes 1.0 s after the crash on a ledge and 1.2 s on the
  floor, and a body 14 px wide leaves a 14 px rock in a few frames of walking.
- Durgan's lift sheds the same rocks (`Rubble`) over his ten-tile ledges, with the same faults.

## What changed

Design bible 7 (the Rock Golem); `docs/art/guardian-briefs.json` (the Foreman's and Durgan's
rockfall); `Rubble`.

- **Marked wherever a hero can stand under it** (`Rubble.marks`, `MARK_HEIGHT`). The floor, and
  any ledge on the way down, carry a mark as wide as the rock from the tell's first frame: a
  shadow under a bright bar with a post at each end. Over a ledge's end the ledge is marked
  only as far as its planks go. A hero whose body is a pixel outside the mark is missed; one a
  pixel onto it is struck.
- **The rock is seen before it falls.** It works loose at the ceiling, shaking harder through
  the tell, and beads of grit fall down the two edges of its path from ceiling to floor.
- Rocks still fall through a ledge's planks. Breaking on them would make the space under a
  ledge a shelter beside the slumped golem, and the fight asks him to watch the floor there.
- **The workbench has a fight frame of the Foreman:** `fights/foreman-rockfall-tell.png`, half
  a second into the rockfall's tell with a rock over the hero beside the slumped golem.
- Looked at in the hall before and after: the hero on a ledge at the tell's first frames and
  mid-tell, and on the floor under a ledge in the workbench's crop.

## Tests

One new test in `tests/test_foreman_arena.gd` (36 checks):
`test_a_falling_rock_is_marked_where_the_hero_stands` reads the marks of the golem's own
rockfall (one over the hero, full width from the first frame, unmoved through the tell), stands
a hero a pixel outside the mark and a pixel onto it on each side on the floor, on a ledge and
under one, reads the mark over a ledge's end, and plays the walk off the mark a quarter of a
second into the tell from the floor and both ledges, both ways.

Mutation checks: with the ledges unmarked (the floor mark alone, as before), nine checks fail.
With the floor mark 8 px wide, ten fail.

Full suite on this PC: 1,601 tests, 44,720 checks passed, 0 failed.

## Open for the Foreman

- The pound's tell still draws him a third narrower than his idle, and his sprite stands about
  67 px over a 46 px body (pass 709). Both wait on an art pass, and three bases already wait
  for Sean, the limit.
- The pound's reach (56 px before him) is not marked on the floor; the fists overhead are its
  only tell. A walk out of it holds in both phases.
- A second rock can hang as near as 40 px to the hero's, which leaves a clear band of 26 px
  between two marks. It is narrow beside the slumped golem under a ledge's end.
- The thrown boulder has no mark where it will land. It is aimed at where he stood as it left
  the hand, and a walk takes him out from under it.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | The Foreman's and Durgan's falling rocks are marked at their width where the hero stands, ledges included. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round goes on in the rush's order: Durgan (`-- --practice=3`), whose first round
left open that a hero on a ledge is out of reach of everything but the falling rocks. Ask of
every mark in the game what this pass asked of the rocks: is it drawn where the hero stands,
not only on the floor. The marsh road's rain and fog overlay is still the grade's first art
defect, and old Hearthroot the first of pass 725's. The workbench's roost-tell picture still
crops Skyrend at the frame's bottom edge. The next independent grade is due at pass 730.
