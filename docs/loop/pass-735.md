# Pass 735: the avatar's lunge is aimed at the hero, marked, and free to land on

Date: 2026-12-15. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on in the
rush's order to the Everbloom's avatar (`-- --practice=11`), whose first round (pass 717) left
open that a jump straight up over the lunge comes down on it, that its code drawing is far
below its hall, and that there is no fight frame of it on the workbench. No PixelLab
generations or Autosprite credits were spent: three guardian bases already wait on Sean's OK
(the limit of three), and nothing here touches a sprite.

## Audit

A scripted hero with the throne's practice kit played the sealed hall in both phases, at every
gap the lunge is chosen from, standing, jumping straight up and jumping back.

- **The drive was a fixed 91 px, whoever it was driving at.** The lunge is picked from 72 px
  (past the cleave) out to 170 px (where the rain takes over), but `lunge` ran
  `LUNGE_SPEED * LUNGE_TIME` and stopped there. At 150, 160 and 168 px a hero who stood
  perfectly still lost nothing: the point came down 59, 69 and 77 px short of him. A third of
  the band the attack exists for was answered by doing nothing.
- **And nothing on the floor said where it would end.** Every guardian's blow since pass 726
  marks what it reaches from the tell's first frame. The avatar marks its rain (pass 717) and
  nothing else, so the only reading of the crouch was its length, learned by being run through.
- **A jump straight up over the drive cost 32 to 40.** At 60, 80 and 100 px, across three lead
  times and both phases, the hero cleared the point and came down on the avatar's body for two
  touches. The fight's own answer to the lunge is a jump; at close range the jump is punished
  for landing where the attack left the boss standing. (The same jump from 120 px and out cost
  nothing, because the drive stopped short of him — the first fault paying for the third.)
- Everything pass 717 fixed still holds: the planks and the dais in the rain's reach, the rain
  running two spikes past him and rising from what he stands on, and the reel and the spent
  burst costing nothing to touch.

## What changed

Design bible 8.9 and the touch table (4.4); `docs/art/guardian-briefs.json`; `EvilAvatar`;
`workbench/capture/capture_all.py`.

- **The drive is measured as it crouches** (`_measure_lunge`, `lunge_run`, called from
  `set_state("lunge_tell")`). It carries as far as it takes the point `LUNGE_POINT -
  LUNGE_END_GAP` (20 px) past where the hero stands at the tell's first frame, between
  `LUNGE_RUN_MIN` 60 px and `LUNGE_RUN_MAX` 150 px, and stops at the hall's wall. `LUNGE_TIME`
  is now a 0.6 s cap on the drive rather than its length. It does not follow him after that:
  he can run or stride away mid-tell and the drive goes where it was marked, as Thane
  Vorrund's leap (pass 732) and the Likeness's heavy (pass 733) do.
- **And the ground it will cover is marked from that frame** (`lunge_mark`, `_draw_marks`, on a
  `MARK_LAYER` node). A bar of the avatar's own crystal light on a dark bed runs along the
  floor from its body's edge out to where the point stops, with a post standing at that far
  end and beads running from the drawn-back blade down to the post. It brightens into the
  drive and is gone the frame it recovers.
- **It lies low behind the point** (`_low`, set as the drive begins to the drive's own length
  plus the recover after it). Its body costs nothing to touch for that time, so the jump the
  lunge asks for is not charged for coming down. `open()` is untouched: the plate still halves
  a blow to its front there, so this is a clean landing, not a free opening.
- **The workbench has its first fight frame of the avatar**, `fights/avatar-lunge-tell.png`:
  0.33 s into the crouch, the hero on the hall floor west of it, the bar lying between them
  with its post just past his heel and the beads running up to the blade. Looked at at 1x and
  2x. The first capture caught the telegraph's white frame and the avatar read as a white
  blob, so the moment moved two frames; the mark itself needed no redrawing, because the
  Evercrown's floor is violet-black and the pale cyan the pass 734 bar had to be argued down
  from reads clean against it.

## Tests

Two new tests in `tests/test_avatar_arena.gd`.

- `test_the_lunge_is_aimed_at_him_and_marked_from_its_tell`: nothing is marked while it walks;
  on the tell's first frame, in both phases and at 80, 110, 140, 160 and 168 px, the bar is
  set, lies on the floor, starts at its own body's edge and runs on past where he stands; a
  hero who stands still is struck at every one of them; the mark is gone once it recovers; and
  crossing behind it mid-tell neither turns the mark nor drags the drive, which ends where it
  was marked.
- `test_a_jump_over_the_lunge_is_not_charged_for_the_landing`: at 60, 80 and 100 px, three lead
  times, both phases, the hero is still in the air as the drive is spent and loses nothing
  coming down on it; it is free to touch from the drive's first frame through the recover after
  it, and is not open there; and walking into it while it stalks still costs a touch.

Pass 717's five tests still hold unchanged, the longer drive included.

The full suite: 45,104 checks, two failures, both performance margins on this machine and
neither touched by the pass — `test_spires_rain_stays_cheap` at 8.06 ms against an 8 ms cap and
`evercrown/proving_scar` at 8.01 ms in `test_every_room_loads_and_settles_inside_the_budget`.
Run again on their own, with nothing else holding the GPU, both pass (8 checks, 0 failed); the
full run had shared the machine with the capture that took the new fight frame.

Mutation checks: with `lunge_run` back at a fixed 91 px, the aim test fails on the drive
finding a hero who stands at 160 and 168 px and on the mark running past him. With
`lunge_mark` returning an empty rect, it fails on the mark being up at the tell's first frame,
lying on the floor and starting at its body's edge. With `harmless_to_touch` back to `open()`
alone, the landing test fails at six of the nine gap-and-lead pairs and on both state checks.
With the measure moved from `lunge_tell` to `lunge`, it fails on the mark running past him and
on the drive ending where it was marked (78 px against 140).

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged; three guardian bases wait on Sean's OK. |
| Bosses | 10 | 99 | The avatar's lunge is aimed at the hero and read off the floor before it comes, and the jump it asks for lands clean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round goes on in the rush's order: the Everbloom's veins (`-- --practice=12`), whose
first round (pass 718) left open that the core's code drawing is crude, that on the top ledge a
step is a poor answer to a flat line, and that there is no fight frame of it on the workbench.
Ask of every attack: is it aimed at the hero; of every landing, is it marked where he stands
from the first frame; and of every arena, is there a surface a hero can stand on where nothing
in a phase reaches him. Still open and worth one small pass: `fights/likeness-heavy-tell.png`
and `fights/vorrund-leap-tell.png` frame both actors in the bottom fifth of a crop clamped to a
tall room's top, so the capture scene needs a way to sit the crop on the ground the actors
stand on. The marsh road's rain and fog overlay is still the grade's first art defect, and old
Hearthroot the first of pass 725's. The avatar's own code drawing is still far below its hall.
