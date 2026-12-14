# Pass 729: the high ledge is no perch, and Gloamweaver's landing is marked

Date: 2026-12-14. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on to
Gloamweaver. No PixelLab generations or Autosprite credits were spent: her sheet is unchanged.

## Audit

Pass 711 made her web hold and her fallen body harmless. It left open that "the high ledge is
out of reach at her chapel", that "the floor shadow under a drop or a taut strand is faint",
and that the ride and limp fall borrow other poses. Played again in the sealed chapel with
pass 728's question: is there a place where nothing she does in this phase reaches the hero.

- **With the Boots, the high ledge was that place.** It stands 144 px over the floor. Her
  leap carries her 70 px and her sweep reaches 28, so in phases 1 and 3 a hero on it (a
  return, or the rush) was out of reach of everything. Twenty seconds there cost nothing, in
  either phase (the test's first mutation). A side ledge, 80 px up, is in her leap's reach
  (pass 711) and the corners are in her body's.
- **The drop was not aimed.** In the vault she struck once she was within 170 px to one side.
  That is the web's reach; for the drop it meant she shivered and fell beside a hero who
  stood still, and lay open. Seen in the first picture of this pass: the hero on the ledge,
  her 80 px to his left, the mark not under him.
- **The mark was her shadow.** A near-black bar at 55% on a dark floor, under the room's fog,
  pulsing between 36 and 68 px wide under a landing 60 px wide. On a ledge she falls through
  there was nothing (pass 727's question: is the mark drawn where the hero stands).
- **Her thread ran down through the floor.** Hanging, she is drawn mirrored, and the thread
  she climbs was mirrored with her: a 200 px line down from her through the high ledge.
- The web's thread, the cut, the ride, the sweep and the pounce held as pass 711 left them
  (its five tests pass unchanged).

## What changed

Design bible 8.3; `docs/art/guardian-briefs.json` (phases, the web, the drop, the strategy,
the key-art prompt); `Gloamweaver`.

- **She climbs after a hero on the high ledge** (`PERCH`, `perched()`, `aloft()`). On his
  feet more than 100 px over the floor when she next chooses, in any phase, she goes up her
  thread instead of rearing, and hunts him from the vault with the web and the drop. Both
  reach the ledge: the web holds him there, and the drop falls through him.
- **She comes down when he does.** In the vault after a hero who is on the floor again, she
  throws no web: she creeps over him, drops, lies stunned her 1.3 s, gathers her legs and
  stalks. So a hop onto the ledge buys the phase 2 exchange, opening included, and no rest.
- **Her second phase does not send her up twice.** If it comes while she is in the vault she
  stays there (the climb turns every blow for a second); if it comes while she lies fallen
  she lies out her time first.
- **The drop is aimed** (`DROP_OVER`). She shivers only once she is within 16 px over him, so
  a hero who stands still is under it. One who keeps moving is never under her: after 3.3 s
  she drops where she hangs, as before.
- **Where she lands is marked** (`landing_marks()`, `_draw_marks`). A bar of lantern light on
  a dark bed with a post at each end, 60 px wide from the tell's first frame, over the room's
  fog; beads of dew run down each edge from her to the floor. A ledge she falls through
  carries the same mark, cut to its planks. The ride down a taut strand is marked the same
  way where it holds him.
- **The thread** is drawn only while she climbs.
- **The workbench has a fight frame of her:** `fights/gloamweaver-drop-tell.png`, a third of
  a second into her shiver over a hero on the high ledge.
- Looked at in the chapel: the drop's tell with the hero on the ledge, before and after the
  aim. The mark under his feet and the beaded edges read at 1x; the floor's mark is below
  the crop.

## Tests

One new test in `tests/test_gloamweaver_arena.gd` (44 checks):
`test_the_high_ledge_is_no_perch` stands the hero on the high ledge for 20 s in phases 1 and
3 (she climbs, throws the web, drops, never rears, and it costs him), on a side ledge and
the floor for 12 s (she stays down), brings him down from the ledge (no web, a drop, and she
stalks the floor), reads the marks of a drop over the ledge, over its end and clear of it,
walks off the mark 0, 10 and 20 frames into the shiver, reads the ride's mark, hangs her 150
and 100 px to one side of a hero who stands still (she comes over him and the drop lands),
runs under her (she gives up and drops), and brings her second phase while she hangs and
while she lies fallen.

Mutation checks: with no perch, 11 checks fail. With the floor's mark alone, 2. With the
old phase-2 climb, 2. With the web still thrown on her way down, 2. With the drop from
170 px, 4.

Full suite on this PC: 1,603 tests, 44,803 checks passed, 0 failed. The first run was cut off
mid-suite for a reason not found (not a test: the test it stopped in passes alone in 5.5
minutes, most of it the HUD drawing 99,999 health as leaf masks every frame).

## Open for Gloamweaver

- A hero who slashes without pause on the high ledge cuts every web and fells her each time,
  for the price of stepping off the drop's mark. He still has to come down to use the
  opening, and the cut is the fight's lesson, so it stays; but the web's thread could ask
  more of him there.
- The drop falls through a hero on the ledge for her touch (18), not the landing's 20, and
  she lands on the floor under him, not on the planks.
- The ride and the limp fall still borrow the leap's pose, and the sheet has no pose for the
  shiver. Her art waits on an art pass; three bases already wait for Sean, the limit.
- At her chapel, without the Boots, the high ledge is still out of reach (pass 711).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Gloamweaver climbs after a hero on the high ledge; her drop is aimed and its landing marked where he stands. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

Pass 730 is the independent grade. Then the second round goes on in the rush's order:
Snapcrown (`-- --practice=6`), whose first round left open that the lash is a thin string of
beads beside a cart-sized bulb, that a jump answers the vine more easily than the Stride the
fight names, and that nothing in the bite's tell says a jump is no answer. Ask of every
attack: is it aimed at the hero, so that standing still is never the answer. The marsh
road's rain and fog overlay is still the grade's first art defect, and old Hearthroot the
first of pass 725's. The workbench's roost-tell picture still crops Skyrend at the frame's
bottom edge.
