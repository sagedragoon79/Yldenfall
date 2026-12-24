# Pass 787: scenery that stands on something, and secrets that keep quiet

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) still waits on PR 870, and three guardian bases already wait for Sean, so no more are made. Next in
the queue were the pass 785 grade's finish errors.

## Fix

- **The dark square in the Broken Shrine's sky** was the shade of its secret, drawn at half size and halfway to the
  corner: the cover's tile layer is scaled down, and the shades laid on it took that scale. Found by hiding one layer at
  a time. All twelve rooms with a secret had the fault; one line fixes them.
- **The cover gave its secret away.** With the shade in place, a ruled edge showed where the cover met the rock:
  the floor shade left the secret's columns out. The cover now has a floor shade of its own, and both fade with it.
- **The Source Hall's strips in midair** were the Sunken Spring's far layer. It is repainted as a cavern of dripstone,
  rooted in the roof and the floor. A first try with terraced basins was dropped: its ledges read as platforms.
- **The Spires' far islands** wear broken crags in place of a level grass line.
- **The deep shade's distance field** is swept in two passes instead of searched cell by cell: the same distances, 1.9 ms
  in the Proving Scar. That room missed the 500 ms load budget on this PC, on main's scripts too (545 ms), beside other
  programs. The whole room builds in 371 ms at best (fastest of five).
- Before and after: `shots/pass-787-finish.png`. Judged in nine rooms, and inside the shrine's secret with its cover faded.

## Tests

- `tests/test_deep_shade.gd`: a cover's shades lie where the room's do, keep to the cover, and leave no edge in the ground.
- `test_the_swept_distance_is_the_searched_one`: the sweep equals the old search on forty random grids.
- `tools/art/test_tilegen.py`: four checks, on the crags, the dripstone's roots and the shipped pictures.
- Mutation checks: the inherited scale, no floor shade on the cover (0.81 darker on one side), an island without its
  crown and a strip of loose stone each failed their test.

The result of the full local suite is in the pull request.

## Bible

New 12.209, and a line in 12.170.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Secrets no longer show an edge; backdrops invite fewer false jumps. |
| Art cohesion | 15 | 98 | The Sunken Spring has a real cavern behind it; other zones' backdrops still read as flat shapes. |
| Bosses | 10 | 99 | Unchanged; three guardians' bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The pass 785 grade's lamps: hard rings of light that fall on no wall or figure.
- No more guardian bases until Sean answers on the three that wait.
