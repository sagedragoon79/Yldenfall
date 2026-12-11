# Pass 711: Gloamweaver's web holds, and a slash brings her down with it

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes Gloamweaver, the fourth
guardian of the rush. No PixelLab generations or Autosprite credits were spent: her sheet is
unchanged.

## Audit

A scripted hero with the Climbing Glove, the Rune Dagger and the Delver's Pick (what the critical
path gives by her chapel) played, with the real controller in the real sealed arena, each thing
the fight asks of him.

- **The side ledges held.** They stand 80 px over the floor against a 68.6 px jump, so each is
  climbed off its wall. A wall jump lands him 110 to 195 px from the wall with the stick let go
  or held toward the ledge, and the ledges run from 80 to 208 px: 16 climbs of 16 a side.
  Steering back at the wall he comes down beside it, short of the ledge, 8 of 8. That is the
  wall refusing a second jump, and stays.
- **The high ledge is not in reach at her chapel.** It hangs 160 px from the side ledges and
  64 px over them; a running jump off a side ledge's end tops 5 px over it and comes down on the
  floor 7 to 29 px past its near end. It was drawn for the second jump this fight tested until
  pass 236. Not changed: nothing in the fight needs it, and it is the Featherstep Boots' on a
  return or in the rush.
- **The sweep** (62 px along the floor, 28 px up it) is walked out of from 50 px or more and
  jumped from 30 to 66 px, the jump pressed anywhere from 0.17 to 0.47 s into the tell. In
  phase 3 its tell is 0.41 s: walk at once or jump in the first quarter second. Held.
- **The pounce** lands where he stood as its tell ended: walking away from her, 0 to 0.5 s into
  the tell, it lands behind him, from 100, 200 and 300 px, in phases 1 and 3. Walking toward her
  under the leap costs 18 near either end of it. Held.
- **A side ledge is no perch.** She stalks under it and her pounce, begun beneath him, carries
  her 70 px straight up into him: a hero who sat on one for 20 s lost ten hits. Held (unlike
  Durgan's).
- **The web's thread** is stepped out of: a hero who walks on, 0 to 0.5 s into the 0.6 s thread,
  is not caught, from under her and from 80 and 160 px off. Held.
- **The web did nothing.** Caught, he was tugged toward her at 150 px/s along the strand, which
  on the floor is 36 px in the 0.9 s from 80 px off, slower than a walk; then it let go. It
  cost nothing and asked nothing. The bible's line for this fight is "keeping your blade ready
  in the dark", and nothing in it wanted the blade. This is older than the new movement.
- **The opening held, by playing.** Stepping out 0 to 0.5 s into her 0.6 s shiver, the drop
  misses, and he turns and cuts her five times (69 of her 260) before she stirs.
- **Fallen, she hurt to touch.** Her body cost 18 (25 through the par armor's share) all the
  1.3 s she lay stunned, and again the moment she started up her thread. A hero who ran in a
  step too far, the natural way to an opening in fog that hides her edges, paid for it. As with
  the Foreman and Durgan, this is older than the new movement.
- **Struck in the vault from a ledge, she costs.** A jump from a side ledge reaches her body
  with an upward cut for 8, and each cut that lands carries him up into her for 18. A trade
  the player can make; not changed.
- **Seen in the pictures:** falling, she kept the thread she hangs by, and it ran from her
  down through the floor.

## What changed

Design bible 8 (the openings table) and 8.3; `docs/art/guardian-briefs.json`; `Gloamweaver`.

- **The strand holds** (`REEL_PULL` along the floor, toward the spot under her): 150 px/s
  against a 165 px/s run, so walking against it he all but stands still.
- **A slash cuts it and she falls with it** (`Gloamweaver.limp`): cut loose she comes down
  where she hung, hurting nothing on the way or where she lands, and lies stunned the same
  1.3 s at one and a half. He runs to her and lands three cuts or more, from anywhere the web
  reaches.
- **Uncut, she rides it down** (state `ride`): for its last 0.35 s the strand is taut, she
  shivers and her shadow gathers at his feet (`reel_taut`); then she comes down it at 560 px/s
  onto where it held him, for 20, and lands on her legs with no opening. A run from the frame
  she lets go is out from under her.
- **Fallen, she does not hurt to touch** until she is on her legs again: lying stunned, starting
  up her thread, and in phase 3 the 0.65 s she now takes to gather her legs (she used to stalk
  at once). Hanging or stalking again she costs 18. The drop itself still lands for 20.
- **Falling, she lets her thread go;** riding, the strand is drawn from her to where it holds.
- The Elven Stride's dash still breaks free, and fells nothing.

Pictures looked at (the taut strand, the ride, the fallen widow beside the hero): the strand
and her shiver read; the floor shadow is as faint as the drop's own, dark on a dark floor.

## Tests

New `tests/test_gloamweaver_arena.gd` (five tests, 108 checks); `test_a_slash_cuts_ripasheikus_web`
now holds that the cut fells her.

- `test_a_side_ledge_is_climbed_off_its_wall`: both ledges, standing and running, four kick
  timings each, three things held; a jump straight up falls short; the high ledge is not made.
- `test_the_sweep_is_walked_out_of_or_jumped`: phases 1 and 3.
- `test_the_pounce_is_walked_away_from_and_a_ledge_is_no_perch`: nine pounces a phase.
- `test_the_web_is_stepped_out_of_or_cut`: nine threads stepped out of; held on the strand; the
  taut tell; the ride and what it costs; the run from under it; twelve cuts (four distances,
  three timings) and the cuts that follow; the Stride's dash.
- `test_the_fallen_widow_does_not_hurt_to_touch`: eight drops dodged and punished from inside
  her legs; standing under the drop; standing in her through the climb's start; phase 3.

Mutation checks: with the fallen widow hurting, 20 checks fail (a cut-loose widow costs 25
where she lands); with the old tug, the hero walks 61 px against the strand in half a second;
with the uncut strand letting go, four checks fail (no ride, no hit, no climb).

Full suite on this PC: its count is in the pull request's description and on the workbench.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Sunken Chapel is walked on the new jump. Eight arenas are not yet. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 98 | Gloamweaver's web asks for the blade and her opening costs nothing to reach. Her high ledge is still out of reach at her chapel. Eight guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

The Haar Wyrm was pass 707, so Snapcrown in boss practice (`-- --practice=6`) is next, then the
rest of the rush's order, one a pass, asking the same of each. For Gloamweaver, later: the high
ledge (bring it in reach of the side ledges, or give it something to be for), the floor shadow
under a drop and a taut strand (too faint on the dark floor), and a cut of her own for the ride
and the limp fall in an art pass (they borrow the pounce and the stunned pose). For Durgan: a
phase 1 that asks a hero off a ledge. A body in the west wall still shows through the Root
Chamber's west door.
