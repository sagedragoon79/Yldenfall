# Pass 726: Gnarlmaw's openings cost nothing to touch, and his plunge is marked at its width

Date: 2026-12-13. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round, begun at the Haar
Wyrm in pass 725, goes on to Gnarlmaw. No PixelLab generations or Autosprite credits were spent:
his sheet is unchanged.

## Audit

Pass 708 played phases 1 and 3 (the ledges, the lunges, the bite's tail) and, of phase 2, only
the cut that reaches the dangling tail from the floor. It came before the first round's second
question ("does the obvious way to the opening cost him", pass 709) was asked of anyone. This
pass asked it of Gnarlmaw, and played phase 2 with the doors sealed as the fight has them.

- **The plunge held as a dodge.** A scripted hero stood at seven places on the floor and six on
  the ledges and ran away from the nearer wall as the dust began, a quarter of a second later, or
  half a second later: clear every time. Standing still is struck, and so is running at the wall
  from its corner.
- **Its tell did not say how wide it was.** The mark on the floor grew from 10 to 32 px over the
  0.8 s, a 3 px shadow at 20% to 60% black on a dark floor, under a hairline down the middle.
  The head that lands is 44 px wide and the rings behind it bow 23 px to each side. It is the
  question pass 725 asked of the Wyrm's geyser: the tell showed where, not how wide.
- **The stuck tail cost a mask to touch.** A hero who walked from clear floor into the sacs lost
  20. Pass 708 had met this and moved the tail 48 px further from the ledge's end so he would not
  drift into it; the Foreman, Durgan, Snapcrown and every guardian after got the other answer,
  that an opening costs nothing to touch.
- **The dangle cost a mask from a ledge.** The tail drops over the hero. On the floor its tip
  stops over his head. On the low ledge the tip stops 6 px into his head, and on the high ledge
  three plated rings hang through where he stands: he lost 20 standing still on either, and an
  upward cut from the low ledge under it cost another. The dangle is the phase's opening, and it
  was dropped on him as a blow.

## What changed

Design bible 8.1; `docs/art/guardian-briefs.json`; `Gnarlmaw`.

- **His openings cost nothing to touch** (`Gnarlmaw.limp`). The three sacs of a stuck tail deal
  no contact damage from the moment he stops until he has pulled free. Everything that hangs in
  a dangle deals none from the drop to the pull-up. A lunge's tail in flight, the plates of a
  stuck body and the whole of a plunge hurt as before.
- **The plunge is marked at its width** (`Gnarlmaw.plunge_mark`, `PLUNGE_MARK_HALF` 24). The
  crack in the ceiling opens to 48 px (32 px, the sacs' width, for a dangle). The floor is
  marked at the full 48 px from the tell's first frame: an amber bar with a post at each end,
  and beads of dust falling down the two edges from ceiling to floor. The hairline is gone.
  A hero a pixel outside the mark is missed; one on its edge is struck.
- **The workbench can take a fight frame of Gnarlmaw.** The capture scene's `--when=state:NAME`
  sees his states (he is a chain of segments under a plain node, not an `Enemy`), and
  `GUARDIAN_MOMENTS` takes frames to wait and game options. Its new entry is the plunge's tell
  three quarters through, with the fight started in phase 2 (`fights/gnarlmaw-plunge-tell.png`).
- Looked at in the room at the tell's first frames and three quarters through, in the
  workbench's crop, and with the tail hanging over a hero on the low ledge.

## Tests

Two new tests in `tests/test_gnarlmaw_arena.gd` (37 checks):

- `test_the_plunge_is_marked_at_its_width_and_left_by_a_run` reads the mark through the tell
  (centred on the hero, full width from the first frame, unmoved), stands a hero a pixel outside
  it and on its edge on each side, and plays the run from thirteen places at three reaction
  times.
- `test_his_openings_cost_nothing_to_touch` walks into the stuck tail, cuts it from inside,
  stays in it as he pulls free, touches a plate of the stuck body (still hurt), and takes the
  dangle on the low ledge and both high ledges, with upward cuts from under it on the low one.

Mutation checks: with every segment's contact damage always on, the second test fails eight
checks (40 lost in the stuck tail, 20 under the dangle). With `PLUNGE_MARK_HALF` at the old 16,
the first fails three (a hero 24 px from the middle is struck outside the mark).

Full suite on this PC: see the pull request's description and the workbench for the count.

## Open for Gnarlmaw

- The hanging tail passes through the high ledge and any sap mound on it; nothing parts for it.
- A hero in a corner under a plunge has one way out, into the room. The mark says where it
  lands, not which way is open.
- With the sacs harmless, `TAIL_REST_FLOOR` (184 px) could come back toward the ledge's end.
  Left as it is: the step off the ledge onto clear floor is played and holds.
- The dangle's own tell is the ceiling crack alone; a hero on the floor is never told that the
  tail stops over his head.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Gnarlmaw's openings cost nothing to touch, and his plunge's mark is as wide as what lands. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round goes on in the rush's order: the Foreman (`-- --practice=2`), asking again what
the first round left open for each. Of every mark on the ground in the game, ask what this pass
asked of the plunge: is it as wide as what lands, from the first frame. The marsh road's rain and
fog overlay is still the grade's first art defect, and old Hearthroot the first of pass 725's.
The workbench's roost-tell picture still crops Skyrend at the frame's bottom edge. The next
independent grade is due at pass 730.
