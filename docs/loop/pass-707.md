# Pass 707: the Haar Wyrm's plume is jumped again

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10): the last part of
the by-hand check of the new movement, "boss arenas whose dodges were timed to the old jump", and
his second item, one guardian a pass: "fix what the new jump and one-wall rule break in its arena,
sharpen one attack's tell or pattern, and bring its art up to the style guide". This pass takes the
Haar Wyrm. No PixelLab generations or Autosprite credits were spent: the Wyrm's redrawn base still
waits for Sean's OK (art pass 9), so no art was generated.

## Audit

A scripted hero played, with the real controller in the Haar Spring, each thing the fight asks of
a jump. The fight was built on a 72 px jump that took 0.36 s to rise; lab A's is 68.6 px in 0.21 s.

- **The platforms:** three steps of four rows (64 px) on each wall. Each is one jump, with no boots
  and no glove. Held.
- **The sag:** a head sags to 110 px over the floor. A jumping upward cut lands from under it and
  from 24 px either side at any point of the jump; a side cut lands near the jump's top. Held.
- **The intakes:** a Deluge bolt leaves 24 px over the feet into a 16 px mouth. Dropping off the
  middle platform, the cast's window is open 10 frames for each side pipe; jumping from the high
  west ledge, 9 frames for the middle pipe. Held.
- **The cistern:** Down + Jump through the grate and one jump back up were already played by the
  real controller (`test_a_grate_lies_over_the_cistern_and_down_and_jump_drops_through_it`). Held.
- **The geyser and the fog** ask for a run, not a jump. Unchanged.
- **The plume did not hold.** The bible says "you jump it". The cloud was 56 px tall and 90 px wide
  at its broadest, rolling at 105 px/s. The new jump is over 56 px for 24 frames (0.40 s). A hero
  running into the cloud closes at 270 px/s and needs 0.38 s to cross it, so the jump cleared it
  only when pressed about 70 px ahead of it: 60 and 80 px both failed, a window of about two
  frames. A jump on the spot never clears it (the cloud takes a second to pass), and with the
  Featherstep Boots the second jump cleared it on the spot at two leads of five.
- **The plume's tell** was a 5 px strip of grey on the floor under the head. In a fight frame it
  is a dash a few pixels tall: it says nothing of how tall the cloud is or which way it will roll.

## What changed

Design bible 8.4; `docs/art/guardian-briefs.json`; `SteamBreath`, `HaarWyrm`.

- **The plume is 48 px tall and 78 px wide at its broadest** (`HEIGHT` 48, `SPREAD_END` 1.4). One
  running jump clears it pressed anywhere from 50 to 100 px ahead of it, eleven frames or more.
  The Boots' second jump rides it out on the spot. A jump on the spot still comes down in it. Its
  speed, life and damage are unchanged, and it is still a broad cloud, not a wave.
- **Its tell is the cloud being born.** Through the 0.9 s wind-up, steam drips from the jaws to
  the floor and banks up where the cloud will start, on the side it will roll to
  (`HaarWyrm.plume_bank`), swelling until it is the fresh cloud's own size, while wisps creep along
  the floor the way it will go. The plume grows out of its tell.
- Looked at in fight frames at the tell's end and with the cloud rolling. The bank is drawn with
  the Wyrm, under the room's fog, so it reads greyer than the cloud it becomes; it is clear at 1x
  but could be brighter.

## Tests

New `tests/test_wyrm_arena.gd` (six tests, 51 checks):

- `test_the_plume_is_jumped_by_running_into_it` jumps the cloud at fourteen leads, 10 px apart, and
  asks for five in a row; then on the spot, without and with the Boots.
- `test_the_plumes_tell_is_the_cloud_being_born` runs the wind-up with the hero on each side: the
  bank lies on the floor, only grows, stands on the side the plume rolls to, and ends at the fresh
  cloud's size and place.
- `test_a_jumping_blade_reaches_every_sagging_head`, `test_the_arenas_platforms_are_climbed_a_jump_at_a_time`
  and `test_each_intake_is_filled_from_where_the_bible_says` hold what the audit found sound.

Mutation check: with the plume back at 56 px by 1.6, the first test fails twice (one lead clears,
where five are asked; the Boots clear two leads of five).

Full suite on this PC: run alongside CI for this pull request; its count is in the pull request's
description and on the workbench.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Lab A is the game's movement (PR 795); Sean's by-hand check is under way. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Haar Spring is walked on the new jump. Twelve arenas are not yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | The Wyrm's plume is fair again and its tell reads; the other guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

The next guardian in boss practice, in the rush's order from the start: Gnarlmaw (`-- --practice=1`),
then the Foreman, Durgan and Gloamweaver, one a pass, each played on the new jump the same way
(what its fight asks of a jump, then one tell). The plume's bank could be drawn over the room's
fog so it is as bright as the cloud. The independent grade is due at pass 710.
