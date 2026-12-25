# Pass 781: the guardians' falls are seen, and the suite runs in parts

**Why this pass.** The first item of the queue: found on Thane Vorrund (PR 870), a beaten guardian may
freeze and vanish. No new notes from Sean. The split runner and the long-journey test came along from
the same queue, because this pass needed the suite.

## Audit

Each death was filmed in its own arena, a frame every 0.2 s (`shots/pass-781-falls.png`).

- Seven guardians froze on the killing blow and then vanished: the six the scan named, and Thane Vorrund
  on main. Only the debris moved.
- Durgan's harness has a frame of its own, broken open. It had never been drawn.
- `Enemy` returns early for the dead, before it redraws and before it counts the hit flash down. The
  Drowned Warden had worked around both by hand.
- Three hidden falls blinked white six times a second; on a sheet that blink would have worn a tell's gold.

## Fix

- `Enemy` draws a foe in its `dying` state on every step and runs out its flash. The Warden's workaround is gone.
- The Foreman, the Captain and the Alpha break up into motes over the last 0.45 s (`Enemy.break_up`).
- The blinking is gone from the Foreman, Durgan and the Likeness. A dead foe never wears a tell's tint.
- Left alone: Thane Vorrund's script, which PR 870 rewrites. The base change shows his kneeling on main too.

## The suite in parts

- `tools/run_tests_split.py` runs every test in parts, 12 at a time, each part with its own `user://`. The
  timing tests go last, three at a time. It fails if a test never ran or the soaks fall under their floor.
- The runner's `--filter` takes `=name` for one test alone.
- `test_a_long_journey_through_the_whole_game_stays_lean` retraces its second lap for the leak check, as
  the journey after the end does. It passed only after other soaks had filled the caches.
- The first split run (22 minutes) passed 1,673 of 1,676. The Warden's fall test had the physics step off, which
  now draws the fall. The spoils test times frames and ran in the crowd; it goes with the timing tests now. The
  Snapcrown's bite was never heard, because the hero stands out of its reach; the tell test drives it.

## Test

- `test_every_guardians_fall_is_seen`: 15 guardians, each drawn to the end of its fall, the flash off half a
  second in, no tell worn, and the three break-ups.
- Mutation checks: with the redraw or the break-up taken out, with the flash left running, and with the Foreman's blink back
  and the tint allowed on the dead, the matching check failed each time.

## Bible

Section 8 has "The fall is seen"; section 14's testing line names the split runner.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | Every fall plays; the Captain, the Alpha and the Hag are still code-drawn blocks. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The catalogue's wrong pictures.
- The Drowned Warden's colors in the room.
- The Marsh Hag Matriarch's base, for Sean's approval.
