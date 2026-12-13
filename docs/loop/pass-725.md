# Pass 725: the Haar Wyrm's geyser is aimed at the hero's feet, and its tell shows the jet's width

Date: 2026-12-13. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The first round ended at pass 719;
this pass starts the second round at the Haar Wyrm. No PixelLab generations or Autosprite
credits were spent: the Wyrm's redrawn base still waits for Sean's OK (art pass 9).

## Audit

Pass 707 played what the fight asks of a jump (the plume, the sag, the intakes, the platforms).
It took the geyser on trust: "the geyser and the fog ask for a run, not a jump". The first
round's two questions came later (can the hero reach the opening by playing; does the obvious
way to it cost him), so both were asked of the Wyrm now, and the geyser was played.

- **The opening:** three Deluge bolts into the intakes, each played by the real controller from
  where the bible says (`test_each_intake_is_filled_from_where_the_bible_says`), and a jumping
  cut reaches every sagging head. Held.
- **Touching it:** the Wyrm and its heads do no contact damage (`contact_damage = 0`). Held.
- **The geyser did not hold.** A scripted hero stood at eleven places across the floor and, as the
  line locked or nine frames later, ran either way, jumped, or jumped and ran. The line was aimed
  at his middle. From across the arena it came in shallow (about 16 degrees), so it ran on a
  body's length behind him before it met the floor and passed over his 54 px body for 120 px in
  front of him. The lock is 0.45 s, a run covers 74 px in it, and the jet holds 1.4 s, longer
  than a jump. At 140 px from the west wall nothing he did left the line. At 60 px only a jump at
  the wall did. From 220 px on, a run worked when pressed on the frame of the lock.
- **Its tell** was a 2 px dotted line that turned solid as it locked, for a jet 18 px wide. It
  said nothing of the jet's width or of where it would strike.
- **The plume's bank** (pass 707's open item) was drawn with the Wyrm, under the room's fog, so
  it read greyer than the cloud it became.

## What changed

Design bible 8.4; `docs/art/guardian-briefs.json`; `HaarWyrm`, `HydraGeyser`.

- **The geyser is aimed at the ground at the hero's feet** (`HaarWyrm.geyser_mark`). The jet ends
  where it strikes, so a step back from the head leaves the line at every distance. Played at
  twelve places across the floor, pressed as it locks and 15 frames late: all clear. On the
  middle and high planks the head is level with him or under him and the line runs on past his
  feet; Down + Jump drops him out from under it. From the low planks a step does. Standing still
  is struck, and so is running in under the head from far off.
- **Its tell closes on the jet's width.** While the line follows him it is the thin spray, down to
  a mark on the ground at his feet. From the lock, two edges stand 30 px to either side and close
  on the jet's half width as it fires (`geyser_edge`), around a white line, over a bar on the
  ground as wide as the jet will strike (`geyser_strike`). The same idiom as the core beam's
  tell (pass 718).
  The edges and the line are beads of spray on the pixel grid: the first drawing filled a
  translucent band between two hairlines, and this pass's independent grade read it as a debug
  overlay.
- **The tells are drawn over the room's fog** on a layer of their own (`WARN_LAYER` 5). The plume's
  bank is now as bright as its cloud.
- **The workbench has a fight frame of the Wyrm.** The capture scene takes `--when=wyrm:geyser`
  (or `plume`, `fog`), and `capture_all.py` has a `GUARDIAN_MOMENTS` list for guardians whose
  wind-up is not a state of their own. The first entry is the locked geyser over a hero on the
  west floor (`fights/wyrm-geyser-tell.png`).
- Looked at in fight frames through the geyser's wind-up, at the plume's bank, and in the new
  workbench picture.

## Tests

Two new tests in `tests/test_wyrm_arena.gd`:

- `test_a_step_back_from_the_head_leaves_the_geysers_line` plays the dodge at twelve floor places
  at two reaction times, from seven places on the planks, and checks that standing and running in
  are struck.
- `test_the_geysers_tell_closes_on_the_jets_width` runs the wind-up: no edges while the line
  follows him, its mark at his feet, the edges wide at the lock and only closing to the jet's half
  width, the jet fired along that line to that mark, and the tells' layer over the fog.

Mutation check: with `geyser_mark` back at the middle of the hero's body, the first test fails
(the west floor is struck) and the second fails its mark-at-his-feet check.

Full suite on this PC, run on the first commit: every test passed but
`test_every_guardians_numbers_are_written_in_bible_8`, which CI failed too. That test reads every
constant with TELL in its name as a wind-up, and the tells' layer was first named `TELLS_Z`. It
is `WARN_LAYER` now. That test and the Wyrm's tests pass on the final commit here, and CI ran the
whole suite on it.

## Open for the Wyrm

- With his back to the west wall (within about 40 px of it) the only answer to the geyser is to
  jump at the wall and climb. It is one answer, and a hard one to read.
- From the high east ledge only the drop answers it. Nothing in the tell says so.
- The code-drawn head's geyser tell is unchanged in shape; only the rig was looked at.
- The Wyrm's art still waits on Sean's OK of the base.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | The Wyrm's geyser can be answered from everywhere it is aimed, and its tell shows its width. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The independent grade is due with this pass (the fifth since pass 720). Then the second round
goes on in the rush's order: Gnarlmaw (`-- --practice=1`), asking again what the first round left
open for each. Of every aimed line in the game, ask what pass 725 asked of the geyser: where it
is aimed on the body, how long it holds, and whether a run in the lock's time leaves it. The
marsh road's rain and fog overlay is still the grade's first art defect. The workbench's
roost-tell picture still crops Skyrend at the frame's bottom edge.
