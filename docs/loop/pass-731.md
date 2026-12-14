# Pass 731: Skyrend's stoop is marked, and ends on the ground it marks

Date: 2026-12-14. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on to Skyrend,
with pass 729's question (is every attack aimed at the hero, so that standing still is never
the answer) and pass 728's (is there a place where nothing the guardian does reaches him). The
queue's second item, the workbench's roost-tell picture cropping the roc at its bottom edge, is
done here too. No PixelLab generations or Autosprite credits were spent: the roc is drawn in
code.

## Audit

A scripted hero stood still for 20 s in each phase at twelve places in the sealed Roost: four
on the open floor, under each side island and the middle island, on the low west landing, a
mid landing and the high plank, and on all three islands' tops.

- **Every attack was aimed and every place was reached.** The volley is thrown at him, the dive
  stoops at him, the storm strikes him three tiles up. Under a side island the feathers break on
  the stone (no feather reached him at any of five places under the islands), but the dive
  reached him there in every phase, coming down through the cloud-stone as the script means it
  to ("nothing stops a storm").
- **Nothing on the ground said where the stoop would land.** Every guardian from pass 726 on
  marks its landing from the tell's first frame; the roc's tell was its scream and sparks alone.
- **The stoop ran on into the stone.** It carried on 60 px past him along its slant and only
  the floor stopped it: under a hero on an island's top it went 42 to 54 px down into the
  island, for 4 to 7 frames of every such dive.
- **On an island's top a step either way was struck.** The 60 px run-on landed the roc up to
  50 px beyond him, further on the islands' tops, where its line is flatter. A step away from
  it, begun 0.1 s before the stoop set, walked into where it landed; a step toward it was caught
  by the slant. Of two tries each way on each island, 0 or 1 was clear. Pass 713 proved "a step
  either way" on the floor only.
- `Skyrend._choose`'s rule that "a player perched high on the islands gets feathers" never ran:
  it swapped a dive for the volley only when the last move was a dive, when alternation had
  already picked the volley. The bible said a perched player always gets the volley.
- In the audit, a phase 3 roc was grounded by the storm alone. That was the audit's doing: it
  re-armed the storm at each new place while a conduit woken at the last was still lit. In play
  the storm strikes 3.2 s apart, so the first of three is drained (6 s) before the third lands.

## What changed

Design bible 8.6; `docs/art/guardian-briefs.json` (the dive's tell, effect and counter);
`Skyrend`; `workbench/capture/shot.gd` and `capture_all.py`.

- **The stoop drops straight onto where he stood** (`stoop_end`, `along_stoop`, `DIVE_KNEE`).
  It slants down to 64 px over that spot, over a standing hero's head, and drops straight onto
  it, landing on the ground under him: the floor, a landing's planks or an island's top
  (`ground_under`). Under an island it still comes down through the stone to the floor.
- **Where it will land is marked from the tell's first frame** (`stoop_mark`, `_draw_marks`):
  a bar of storm light as wide as the roc (64 px) with a post at each end, on that ground under
  his feet, over the fog, in the style of Gloamweaver's landing. Two edges of yellow and violet
  beads, each on a dark bed so the rain's streaks don't swallow them, run down from the roc's
  underside to the posts, so the mark says what comes down on it and that a jump under it is
  still in its path. It moves with him while the roc keeps over him and holds still once the
  stoop sets, until it lands.
- **The dead perch rule is gone**, and the bible says what the fight does: it alternates the
  volley and the dive wherever he stands.
- **The workbench centres a flying guardian in its crop** (`shot.gd`): with its feet near the
  bottom edge, the roost-tell picture cut the roc half out of the frame. And it has a new fight
  frame, `fights/skyrend-dive-tell.png`: a third of a second into the tell, the mark under a
  hero on the west island's top.
- Looked at in fight frames at 1x and zoomed: the tell over the west island's top (the beads at
  first read as rain specks, hence the dark beds), over the open floor beside a landing, and
  over the middle island with the roc right overhead; and the roost-tell crop, now whole.

## Tests

New `test_the_stoop_is_marked_where_it_lands_and_ends_on_his_ground` in
`tests/test_skyrend_arena.gd` (72 checks). At eight places (the open floor twice, the floor
under the west and the middle island, a landing's planks, and all three islands' tops), with the
roc coming from either side: on the tell's first frame the mark is 64 px wide on his ground,
under his feet; it holds through the stoop; the roc lands on it exactly and no lower; standing
on it he is struck; climbing away nothing is marked. On the three islands' tops and the floor, a
step off it either way begun 0.1 s before the stoop sets is clear (2 of 2 each way) and a jump
under it is struck.

Pass 713's dive test still holds unchanged: a step either way and a stride either way from 0
to 420 px off, the stoop no further than 140 px to one side, the step 0.3 s into the stoop too
late.

Mutation checks: with the old stoop (60 px on along the slant, stopped by the floor alone) 25
checks fail: the mark is off his feet on the floor, the landings and the islands, the roc lands
42 to 54 px into an island's stone, and a step either way on an island's top is struck. With no
mark through the tell, 16 fail.

Full suite on this PC: its count is in the pull request's description and on the workbench.

## Open for Skyrend

- Under a side island the feathers break on the stone and only the dive reaches him, coming
  down through the island. That is the script's rule ("nothing stops a storm"), but the roc's
  body is drawn passing through stone for a few frames. A low swoop in under the island from
  its open side would keep it out of the stone.
- The coming over (`dive_seek`) has no sound of its own (pass 713).
- The roc is drawn in code; its art waits on Sean's OK of the base.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Skyrend's stoop is marked on the ground under the hero from the tell's first frame and lands on it, so a step off the mark either way answers it on every island's top as on the floor. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round goes on in the rush's order: Thane Vorrund (`-- --practice=8`), whose first
round left open that the fallen king is drawn upright. Ask of every attack: is it aimed at the
hero; of every landing, is it marked where he stands from the first frame; and of every answer
the bible names, does it hold on every surface he can stand on, not only the floor. The marsh
road's rain and fog overlay is still the grade's first art defect, and old Hearthroot the first
of pass 725's.
