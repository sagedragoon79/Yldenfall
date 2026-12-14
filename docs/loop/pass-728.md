# Pass 728: Durgan's stomp shakes the ledges

Date: 2026-12-14. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on to Durgan.
No PixelLab generations or Autosprite credits were spent: the sheet is unchanged.

## Audit

Pass 710 lengthened the ledges, made the buried drill harmless to touch and sent the dive
through the planks. It left one thing open: "a hero on a ledge is out of reach of everything
but the falling rocks, so phase 1 never asks him down". Played again in the sealed lift:

- **A ledge was a place to live.** The charge passes under a hero on a ledge and buries the
  drill in the wall beside him. The stomp was chosen only within 90 px, and its slam and wave
  are on the floor. So in phase 1 a hero who climbed once was handed a buried drill about
  every 3 s, with nothing to read and nothing to answer.
- **The new jump floats longer than the stomp's tell.** A held jump is 0.9 s in the air; the
  tell is 0.7 s (0.56 s from phase 2). A first build that jolted only on the frame the stomp
  lands was answered by a jump pressed at any moment of the tell, the first frame included.
- Pass 727's question, is a mark drawn where the hero stands, not only on the floor: the dive's
  ring is on the floor because the dive lands there (a hero on a ledge is missed, as tested).
  The rocks were done in pass 727. The stomp had no mark off the floor because it did nothing
  there.

## What changed

Design bible 8.2 (phase 1); `docs/art/guardian-briefs.json` (phase 1, the stomp, the
strategy); `Durgan`.

- **The stomp shakes both hanging ledges** (`Durgan.ledges`, `ledge_under`, `_ring_ledges`).
  The ledges are read from the room, each run of planks over the lift's floor. As the stomp
  lands the planks ring for 0.4 s (`LEDGE_RING`): a hero who stands on a ledge in that time,
  or comes down on one, is jolted for 14 (`LEDGE_SHAKE`, between the wave's 12 and the slam's
  22), once a stomp. On the floor under a ledge he is not shaken.
- **Marked where he stands, from the first frame** (`_draw_ledge_marks`). Through the tell
  each ledge carries a bright bar along its whole length with a post at each end (the marks a
  falling rock wears, pass 727), flashing with the hull's tell; the planks rattle harder as
  the hull rears and grit falls from under them. As it lands the bar is thrown up white and
  settles while the planks ring.
- **The answers.** A drop through the planks answers it whenever he does it. A jump is timed
  to the hull's fall: pressed from 0.2 s into the tell in phase 1 (0.1 s in phase 2) to its
  end, he is in the air until the planks are still.
- **What it chooses** (`_choose`). With him on a ledge the hull stomps wherever it stands,
  not only within 90 px, and never twice running: the charge that follows passes under him
  into the wall, the opening he climbed for. The ledge is still the answer to a charge.
- **The workbench has a fight frame of Durgan:** `fights/durgan-stomp-tell.png`, 0.4 s into
  the stomp's tell with the hero on the west ledge and both ledges marked.
- Looked at in the lift: the tell with the hero on a ledge, cropped around the hero and around
  the hull. The first mark (a 2 px bar at half strength) was hard to find at 1x; it is 3 px at
  0.7 to full strength now, with 2 px posts.

## Tests

One new test in `tests/test_durgan_arena.gd` (39 checks):
`test_the_stomp_shakes_a_hero_off_the_ledges` reads the two ledges from the room, stands the
hero at five places on them in both phases (the mark under his feet from the tell's first
frames, jolted for 14 and by nothing else), presses a held jump every 3 frames through the
tell (the last 0.3 s all clear, the first frame does not), drops through 0.2 s in, stands on
the floor under a ledge, and reads what the hull chooses with him on a ledge (the stomp, then
a charge that buries the drill under him) and on the floor far off (the charge).

Mutation checks: with no jolt, 12 checks fail. With the choice blind to the ledge, two fail.
With no ring (the jolt on the landing frame alone), the first-frame jump clears it and two
fail.

Full suite on this PC: 1,602 tests, 44,759 checks passed, 0 failed.

## Open for Durgan

- A hero under a ledge beside the wall the drill rams is still the safest place for a charge
  from the far side: the drill buries beside him. That is the fight's lesson (bait it with a
  wall at your back) and stays.
- In phase 2 the dive still answers a hero on a ledge by landing on the floor beneath him, and
  misses. With the stomp shaking the ledges every other attack that no longer makes a ledge
  safe, but the dive's ring is drawn on the floor, not where he stands.
- The stomp's hull and the jolt on the ledge are 300 px apart; nothing but the bars and the
  planks' rattle joins them. A crack of dust running up the wall to the ledge as the stomp
  lands would say how the slam reaches him.
- The sheet has no pose for the stomp landing on the ledges' side; the art waits on an art
  pass, and three bases already wait for Sean, the limit.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Durgan's phase 1 asks a hero on a ledge down: the stomp shakes both ledges, marked from the first frame. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round goes on in the rush's order: Gloamweaver (`-- --practice=4`), whose first
round left open that the high ledge is out of reach at her chapel, that the floor shadow under
a drop or a taut strand is faint, and that the ride and limp fall borrow other poses. Ask of
every attack what this pass asked of the stomp: is there a place in the arena where nothing
the guardian does in this phase reaches the hero. The marsh road's rain and fog overlay is
still the grade's first art defect, and old Hearthroot the first of pass 725's. The
workbench's roost-tell picture still crops Skyrend at the frame's bottom edge. The next
independent grade is due at pass 730.
