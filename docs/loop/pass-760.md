# Pass 760: the last boxed marks become light

Date: 2026-12-19. No new notes from Sean. The queue's first item (the guardians' coarse shapes)
waits on Sean's OK of the PixelLab bases, so this pass takes the next one: what pass 759 left of
the pass 755 grade's third defect, **"the tells look like debug overlays"**. Six marks were still
drawn as a bar in a black box with square posts.

No PixelLab generations, credits or Autosprite credits were spent.

## Audit

Each of the six drew its own mark on the pre-759 pattern:

- the core's lance (`core_beam.gd`) and the heart's burst (`everbloom_heart.gd`): a 3 px bar in a
  5 px black box, a 2 by 7 px post in a 4 by 8 px black box at each end;
- Durgan's stomp (`durgan.gd`): the same bar and posts on each hanging ledge, and the crack of
  light up the wall as a 2 px line in a 4 px black bed;
- the Foreman's pound (`foreman.gd`), a falling rock (`rubble.gd`) and Gnarlmaw's plunge
  (`gnarlmaw.gd`): a black box the size of the mark, a 2 px bar and a post at each end.

The lance's mark also had no source: the bar lay on the ground with nothing joining it to the eye
but the thin line (the pass 753 grade: "no origin glow, falloff or impact flare").

## The fix

All six draw through `TellMark` (`scripts/bosses/tell_mark.gd`, unchanged):

- **The core's lance, the heart's burst**: a line of their own light with a 12 px flare at each
  end. While the lance is a tell, six sparks run down it from the eye and stop 4 px over the
  ground it will burn (`CoreBeam.MARK_SPARKS`, `MARK_SPARK_LIFT`).
- **Durgan's stomp**: the line and flares ride the rattling planks as the bar did, and are thrown
  white as the stomp lands. Each lit step of the crack up the wall is a flare, wide where it
  leaves the step under it and one pixel at its tip, with no bed.
- **The Foreman's pound**: the flares stand as high as the fists reach (30 px), as the posts did,
  which is what says a jump clears it.
- **A falling rock**: the line on every surface under it, and an 8 px flare at each end of a
  full-width mark (`Rubble.MARK_POST`: the smaller blow, and several fall at once).
- **Gnarlmaw's plunge**: the line and 12 px flares in amber on every surface it drives through.

No mark's place, width or timing changed: `ground_mark`, `burst_ground_mark`, `ledges`,
`pound_mark`, `marks` and `plunge_marks` are untouched, and so is every hitbox.

Looked at in the six fight frames (`core-beam-tell`, `heart-burst-tell`, `durgan-stomp-tell`,
`foreman-pound-tell`, `foreman-rockfall-tell`, `gnarlmaw-plunge-tell`) beside the frames from
before. Each mark reads as light on the ground. Two things seen and left: the sparks down the
lance are sparse at 1x (six over a long line), and Gnarlmaw's crack in the ceiling is still a flat
amber rectangle.

## Test

`test_a_guardians_mark_is_light_with_a_falloff_not_a_box` (`tests/test_boss.gd`, now 80 checks)
reads all twelve scripts: each of the six new ones still has the function its mark is drawn in,
lays the mark and its ends with `TellMark`, and draws no black bed there; the lance has its
sparks; a rock's flare is shorter than a guardian's; the pound's flare stands as high as the fists
reach; the bible says so. Mutation checks: a black box put back under the pound fails one check;
the rock's bar drawn by hand fails one.

## Bible

Section 8, "A mark is light, not a box", says the last six moved over in pass 760 and what is
particular to each. `docs/art/guardian-briefs.json`: the tells of Gnarlmaw's plunge, the
Foreman's pound and rockfall, Durgan's stomp and the core's lance say line, flare and sparks.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Twelve marks are drawn one way; their place and timing are unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | No guardian's mark is boxed; the spikes' marks and the Wyrm's geyser still draw their own. |
| Bosses | 10 | 99 | Unchanged fights; the lance's mark has a source. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The crystal spikes' marks (`crystal_spike.gd`) and the Wyrm's geyser, which draw their own;
  Gnarlmaw's crack in the ceiling, a flat amber rectangle; denser sparks down the core's lance.
- The pass 755 grade's further defects (the queue's next item): dead black framing first.
- The lineup tool cannot show a foe that draws at a negative `z_index` (the Warden).
- The standing guardian item's fourth round starts with the Haar Wyrm (`-- --practice=1`).
- Still open: the 100 ms room budget (pass 746); the 13th palette ramp, waiting on Sean (pass
  740); painting the Everbloom's heart on the core's pattern (pass 753); a fall with the cloak
  blown up (pass 755).
