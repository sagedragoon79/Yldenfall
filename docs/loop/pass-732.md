# Pass 732: Vorrund's leap is aimed at the ground the hero stands on, and marked

Date: 2026-12-14. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on in the
rush's order to Thane Vorrund, with pass 728's question (is there a place in the arena where
nothing the guardian does in this phase reaches the hero) and pass 731's (does every answer the
bible names hold on every surface he can stand on, not only the floor). No PixelLab generations
or Autosprite credits were spent: the king is drawn in code, and his base still waits on Sean's
OK.

## Audit

A scripted hero stood still for 20 s in phases 1 and 3 at five places in the sealed Hall of
Still Water: the open floor, the floor by the dais's face, the dais's top at its front and at
its back, and the floor with the king already on the dais.

- **On the dais's top nothing reached him at all.** 20 s, phase 1 and phase 3, cost 0. The axe
  cannot reach 96 px up; the leap was clamped to 24 px short of the dais and landed on the hall
  floor. At the dais's front the king walked into its face and stood there, 71 px from the hero
  and one tile below, chopping at nothing for the whole 20 s (1,074 frames of walking, no blow
  landed). At its back he leapt over and over, each leap landing on the floor at x 712 and
  reaching nothing.
- On the floor everything reached him, as pass 714 left it: 736 to 768 lost in 20 s on the open
  floor and at the dais's foot, 288 to 504 at the one place where only the chop and the sweep
  come (he stands at the edge of the combo's reach and the leap's).
- **Nothing on the ground said where the leap would land.** Every guardian from pass 726 on
  marks its landing from the tell's first frame; the king's tell was his crouch and swell alone.

## What changed

Design bible 8.7; `docs/art/guardian-briefs.json` (the leap's tell, effect and counter, and
phase 1); `ThaneVorrund`; `workbench/capture/capture_all.py`.

- **The leap takes the ground under the hero** (`ground_under`, `leap_end`): the hall floor, or
  the dais's top, which he sails onto with his collision off as he sails to the throne, and
  comes down from the same way. He leaps after a hero on other ground than his own at any range
  (`OTHER_GROUND`), not only at 150 px, so the dais is no perch in any phase. Landing on the
  floor he stands clear of the dais's face, so the mark never promises ground his shoulders
  cannot take.
- **Where he will land is marked from the tell's first frame** (`leap_mark`, `_draw_marks`): a
  bar of crystal light as wide as the slam (72 px, `SLAM_REACH`) with a post at each end, on
  that ground under his feet, and two lines of beads down from the axe to the posts, each bead
  on a dark bed so the hall's water and dust don't swallow it. It follows him while the king
  gathers and holds still once the king is in the air, until it lands. Gloamweaver's landing
  (pass 729) and Skyrend's stoop (pass 731) are drawn the same way.
- **The cracked king's spikes run along his own ground** and stop where it does, instead of
  always bursting out of the hall floor under a king who stands on the dais.
- Looked at in fight frames at 1x and 2x: the tell over the dais's top with the king below it
  (the bar reads clear of the dais's own crystal fringe, hence the posts), and the tell on the
  open floor with both on the same ground, the beads running back to the axe. The workbench has
  a new fight frame, `fights/vorrund-leap-tell.png`: 0.4 s into the tell, the mark under a hero
  on the dais's top.

## Tests

New `test_the_leap_is_aimed_at_his_ground_and_marked_where_it_lands` in
`tests/test_vorrund_arena.gd` (81 checks). At five places in both phases: on the tell's first
frame the mark is 72 px wide, centred under his feet, on the ground he stands on; it holds
still once the king is in the air; the king lands on it exactly and on that ground, not the
floor below it; standing on it he is struck; and a step off it, begun as the king leaves the
ground, is clear of the slam. What the slam costs is counted from the flight's last frame: a
hero who walks west under the king's arc on the dais is charged 16 for the touch, which is the
duel's own rule and not the landing's.

Pass 714's four tests still hold unchanged: the climb up one turn of the glass, the thrown king
at the dais's foot, the reeling king's cuts, the stepped leap and jumped wave, and the cracked
king's jumped spikes.

Mutation checks: with the old leap (the hall floor, clamped 24 px short of the dais) 16 checks
fail: on the dais's top the mark holds 178 px off where it lands, he comes down on the floor
96 px below, and standing on the mark costs nothing. With no mark through the tell, 50 fail.

Full suite on this PC: its count is in the pull request's description and on the workbench.

## Open for Thane Vorrund

- The fallen king is drawn upright (pass 714): "fallen" leans him 4 px and crouches 2, which is
  a stumble, not a king thrown off his dais. He needs a pose of his own, lying on his side with
  the axe fallen beside him.
- On the dais's top the hero's answer to the leap is a step west, under the king's arc, which
  costs 16 to touch; a step east runs out of dais in 38 px. The dais is 192 px wide and the
  slam takes 72 of it.
- His art waits on Sean's OK of the base (`shots/thane-vorrund-base-for-approval.png`).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | The dais's top is no longer a place where nothing the king does reaches the hero, and his leap is marked on the ground he stands on from the tell's first frame. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round goes on in the rush's order: the Likeness (`-- --practice=9`), whose first
round left open that its shadow is drawn from the old hooded sheet and that the Arcana shadow
backs off a landing's edge and climbs again. Ask of every attack: is it aimed at the hero; of
every landing, is it marked where he stands from the first frame; and of every arena, is there
a surface a hero can stand on where nothing in a phase reaches him. The marsh road's rain and
fog overlay is still the grade's first art defect, and old Hearthroot the first of pass 725's.
