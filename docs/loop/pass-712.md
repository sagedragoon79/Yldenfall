# Pass 712: Snapcrown's jaws take their aim, and its vine strikes where it is drawn

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes Snapcrown, the sixth
guardian of the rush. No PixelLab generations or Autosprite credits were spent: the Bloom is
drawn in code.

## Audit

A scripted hero with the Climbing Glove, the Rune Dagger, the Delver's Pick, the Featherstep
Boots, the Deluge and the Elven Stride (what the critical path gives by the Crown-Leaf) played,
with the real controller in the real sealed arena, each thing the fight asks of him.

- **The perches and pods held.** The low perches stand 96 px over the leaf against a 68.6 px
  jump: one jump tops out under them, and the Boots' second jump lands on them. Landing on a
  pod throws him onto the high perch over it. Neither is a rest: the seeds are aimed at him
  wherever he stands, and found a hero on either perch within 20 s (unlike Durgan's ledges).
- **A torn gap held.** Four tiles (64 px): jumped at a run from its lip, or strided.
- **The seeds held.** Walking on from where he stood as the bulb swelled, none lands.
- **The lunge with a wall at his back held, nearly.** Cornered in phase 3 a stride toward the
  plant comes out past it, but a stride that cleared the bite was then charged 10 (15 through
  the par armor's share) for touching the shell as it came down behind the teeth.
- **The open jaws hurt to touch.** The one opening, the jaws hanging open on the leaf, cost 10
  a touch: a hero who ran in to 20 px of them or less lost 30 in the 1.3 s and landed two cuts
  where one who stopped at 40 px landed six. As with the Foreman, Durgan and Gloamweaver, this
  is older than the new movement.
- **The bite took its aim as it fell.** It aimed on the frame the lunge began and came down in
  0.18 s, in which a run covers 30 px of the 35 he needs. So a step away worked only when it
  carried him out of the bite's 110 px range (begun in the tell's first sixth of a second from
  70 px or more), and the stride had a hole in it: pressed at once or in the last tenth of a
  second it cleared, pressed half way through the tell from 30 px it was bitten where it
  ended. An answer that works early and late but not between is not one a player can learn.
- **The vine struck before it was drawn.** The lash hit all 170 px of its reach on its first
  frame, while the vine was drawn running out over the next 0.175 s: a hero at the far end was
  struck a sixth of a second before it reached him. The bible's "stride through it" worked
  only pressed in the 0.1 s before the lash showed at all. The jump held (pressed 0.17 to
  0.57 s into the 0.6 s tell).
- **Found on the way:** the workbench's capture scene could not see the Bloom's tells. It
  looked for foes in the `enemy` group, and the Bloom, struck only through its head, is in
  `boss` alone.

## What changed

Design bible 8 (the openings table) and 8.5; `docs/art/guardian-briefs.json`; `Snapcrown`;
`workbench/capture/shot.gd`.

- **The jaws cost nothing to touch** as they bite, hang open and are drawn back up
  (`Snapcrown.harmless_to_touch`). The bite itself still lands for 24. Swaying or rearing, the
  head costs 10 (`HEAD_TOUCH`), as before.
- **The jaws hold wide, and fall where he stood as they stopped** (`BITE_LOCK`, 0.1 s): for the
  last tenth of a second of the tell the head stops rearing and trembles, its aim taken. From
  the hold to the landing is 0.28 s, so a step away begun any time before the jaws stop is
  out from under them, at any distance, and so is a stride at any point in the tell. A step
  begun as they fall is too late. The tell's length is unchanged (0.55 s, 0.44 s from phase 2).
- **A runner marks the vine's reach, and the lash strikes only as far as it has come**
  (`WHIP_OUT`, `whip_reach`, `_draw_runner`): through the tell a thin thorned runner creeps out
  along the leaf to a pink bud 170 px off and hurts nothing. Then the lash runs out along it
  from the root in 0.175 s, a pale knot at its head, and its hit grows with it. A stride into
  the lash as its head arrives goes through it; a jump pressed up to 0.03 s before the lash
  begins still clears it.
- **The capture scene** counts the `boss` group's tells, and `--when=state:NAME` saves a frame
  once a foe is in a named state (a blow in flight, an opening).

Pictures looked at (the runner under the hero's feet late in the tell, and the lash 4 and 9
frames out): the runner and its bud read against the leaf at 1x and 4x, and the lash's knot
shows where it strikes next. The lash itself is still a thin string of beads; see Next.

## Tests

New `tests/test_snapcrown_arena.gd` (four tests).

- `test_the_bite_is_strided_away_from_and_the_open_jaws_do_not_hurt_to_touch`: phases 1 and 2,
  three distances, four timings each of a stride and of a step away; the aim against where he
  stood; the late step bitten; the opening run in on to 40, 20 and 6 px; the swaying head.
- `test_the_vine_strikes_only_as_far_as_it_has_come`: when the lash reaches 30, 100 and 175 px;
  the runner harmless; past the bud; twelve jumps a phase; a stride into the lash's head.
- `test_the_lunge_is_strided_through_with_a_wall_at_his_back`: four strides, the cuts that
  follow, the corner stood in, the chase outrun.
- `test_the_perches_the_pods_and_a_torn_gap`.

Mutation checks: with the jaws hurting again, nine checks fail (30 lost at 20 px and at 6 px,
two cuts for six, and the cornered hero's cuts); with the lash at full reach at once, the far
end is struck on the same frame as the near; with no hold, six checks fail (6 of 12 steps away in each phase, and the jaws land 42 px from where he stood).

The scripted hero's placement first left him touching the dormant head, and the hurt's
invulnerability carried into the next trial and passed checks that should have failed. The
suite now sets him down with the head's hitbox off and waits out any invulnerability.

Full suite on this PC: its count is in the pull request's description and on the workbench.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Crown-Leaf is walked on the new jump. Seven arenas are not yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | Snapcrown's bite has one answer at any distance, its vine strikes where it is drawn, and its opening costs nothing to reach. Seven guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

Skyrend in boss practice (`-- --practice=7`) is next, then the rest of the rush's order, one a
pass, asking the same of each. For Snapcrown, later: the lash is a thin string of beads beside
a bulb the size of a cart (a thicker vine with a weighty arc, in an art pass); the fight names
the Stride as what it tests, and a jump still answers the vine more easily than a stride does;
and a jump is no answer to the bite at all, which the tell does not say. For Gloamweaver: the
high ledge, the faint floor shadow, a cut of her own for the ride. For Durgan: a phase 1 that
asks a hero off a ledge. A body in the west wall still shows through the Root Chamber's west door.
