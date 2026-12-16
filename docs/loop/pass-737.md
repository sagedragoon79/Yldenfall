# Pass 737: the heart's burst marks the ground it blasts

Date: 2026-12-16. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round reaches the last of
the thirteen, the Everbloom's heart (`-- --practice=13`), whose first round (pass 719) left open
that its code drawing is crude and that there is no fight frame of it on the workbench. No
PixelLab generations or Autosprite credits were spent: three guardian bases already wait on
Sean's OK (the limit of three), and nothing here touches a sprite.

## Audit

A scripted hero with the chamber's practice kit played the sealed chamber in every phase, with
the real controller, on the floor and on both low ledges.

- **The burst marked nothing on the ground.** Every guardian's blow since pass 726 marks what it
  reaches on the ground from the tell's first frame. The burst that ends a root's hold in phase 3
  had the heart flashing white and one thin 56 px ring drawn in the air about its middle, and
  nothing at all on the floor.
- **And it is the one blow that lands where the hero has just been standing.** A root dragging
  the heart to the floor is the fight's only opening, and only a swing of the Severance cuts it
  there, so by the tell's first frame he is always inside the blast, having walked in to cut. The
  other three blows are answered by reading the room; this one is answered by knowing, from
  having been hit, how far back to go.
- **The ring in the air is not the ground's own width.** The ball's widest point is at the
  heart's middle, 28 px over the floor, and the ground is the chord under it: at the nearest
  height of a standing body the blast takes him out to 63 px either way from under the heart, so
  the ring says less than the truth at the one height the player reads.
- **A hero on a ledge is taken too.** The ledges stand 64 px over the floor and the bound heart's
  middle 28 px over it, so a body on a ledge comes within 36 px of the middle and the blast still
  reaches 50 px either way along the ledge. Nothing said so, and a ledge is where a hero who has
  just cut it stands.
- Everything pass 719 held still holds: each ledge is one jump from the floor, the root called
  with him up to 300 px off he walks in and cuts for 48 or more of the heart's 300 at no cost in
  both phases, a slash cracks the seed sown on him on the floor or a ledge, a step leaves the
  beam's line, the wave leaves no place to stand and is jumped, and he walks out of the burst.

## What changed

Design bible 8.9; `docs/art/guardian-briefs.json`; `EvilHeart`; `scripts/game.gd`;
`workbench/capture/shot.gd` and `workbench/capture/capture_all.py`.

- **The ground the burst blasts is marked** (`EvilHeart.burst_ground_mark`, `burst_mark`,
  measured once on the tell's first frame). A bar of the heart's own crystal on a dark bed, with
  a post standing at each end, lies on the surface the hero stands on, or on the first ground
  under him if he is in the air (`BURST_MARK_DROP` 240 px), and brightens as the root lets go.
- **As wide as what the blast takes**: the ball's own half width at the nearest height of a body
  standing on that surface, and half a body (7 px) more, because the blast takes him by whatever
  part of him comes closest, which is exactly what `_burst` measures. So 126 px across on the
  floor under it, and 100 px on a ledge 64 px up, where the ball reaches only from below.
  Clipped to the ground that is actually there (the ledge's own 128 px), and rounded out to whole
  pixels so the bar is drawn on the grid and is never narrower than the blast.
- **It holds where it was measured.** Like the core's beam (pass 736), the avatar's drive (pass
  735) and the Thane's leap (pass 732), it does not follow a hero who walks off it mid-tell: the
  heart is already held at the floor when the tell begins, so where it is measured is where the
  blast will come from. A surface the ball cannot reach at all is not marked, which is the truth.
- Nothing about the burst itself changed: the same `BURST_RADIUS` 56, the same 14 damage, the
  same `BURST_TELL` of half a second, the same flash.
- **The workbench has its first fight frame of the heart**, `fights/heart-burst-tell.png`: the
  burst's tell with the bar lying on the floor the hero cut it from. `--boss-hp` now starts the
  heart in the phase that fraction of its health belongs to, lighting the springs' lights it has
  already freed, because the burst is a phase 3 blow and the fight begins at full. The capture
  scene learned a `heart:burst` moment (`Shot.moment`), because the burst is no state of the
  heart's own.

## Tests

Two new tests in `tests/test_heart_arena.gd`.

- `test_the_bursts_ground_is_marked_from_its_tells_first_frame`: a root's hold alone marks
  nothing; the tell's first frame lays the bar on the floor he stands on, reaching both ways from
  under the heart; it is held there while he walks off it; and a hero on a ledge has his own ledge
  marked, at the ledge's own height, shorter than on the floor and clipped to the ledge that is
  there.
- `test_the_bursts_mark_is_as_wide_as_what_it_blasts`: standing at nine offsets either side of
  the held heart, the mark tells the truth at every one - a body whose middle is inside it is
  blasted and one outside it is spared, with no place in between.

Pass 719's five tests still hold unchanged.

Mutation checks. With the mark left empty, both tests fail (12 checks): the bar is never up, has
no height and reaches nowhere, and the mark says the blast misses a hero it takes at every one of
the nine offsets. With it measured every frame instead
of once, it follows him off the floor and the "held there" check fails. With it measured on the
chamber's floor whatever he stands on, the ledge is marked at the floor's height and its clipping
check fails as well. With the half body left off the width, the second test fails at the two
offsets either side of the edge, where the blast takes a body the mark called clear.

The full suite was run locally twice and is not a clean measurement this pass, for the same
reason as pass 736: another application holds this PC at 100% CPU (Elgato Wave Link, 77,000 s of
CPU on one process, and a game at 59,000 s), so the run overran its own timeout both times
before printing a summary. 1,590 tests passed and six failed, every one of them a wall-clock
performance budget and every one with no CPU time behind it: `test_every_room_loads_and_settles_
inside_the_budget`, `test_every_boss_fight_holds_the_frame_budget`, `test_the_boss_rush_and_
damage_numbers_stay_lean`, `test_every_foes_spoils_rest_in_its_room`, `test_spires_rain_stays_
cheap` and `test_a_journey_after_the_end_stays_lean`, whose spikes are reported as "main thread
on CPU 0 ms" (191.8 ms in `evercrown/proving_scar`, a room this pass does not touch). CI's `test`
job runs the same suite on a clean runner in 45m33s and is the measurement that counts for this
pass; it is green, and so is `mix`. The Heart's seven arena tests passed in both local runs.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged; three guardian bases wait on Sean's OK. |
| Bosses | 10 | 99 | The last of the thirteen now says on the ground where its one unanswerable-by-reading blow lands, so every guardian's blow is marked. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round has been round all thirteen guardians. What each one left open is written at
the end of its own pass, and the common thread is art, not mechanics: the avatar, the veins, the
core and the heart are all code drawings far below their halls, and three guardian bases wait on
Sean's OK before any animation can be made. So the next pass is the independent grade (pass
738), and after it the queue's own art items: the marsh road's rain and fog overlay, still the
grade's first art defect, and old Hearthroot, the first of pass 725's. One small mechanical item
is still open from pass 733: `fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png`
frame both actors in the bottom fifth of a crop clamped to a tall room's top, so the capture
scene needs a way to sit the crop on the ground the actors stand on.
