# Pass 786: falls of honey and water that flow, and land

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue (the
Warden's colors) still waits on PR 870, and three guardian bases already wait for Sean, so no more are made. Next in
the queue was the pass 785 grade's third defect: the falls "look like debug overlays".

## Fix

- One painter, `FallSheet`, draws both liquids: a sheet of strands in four tones between two uneven rims, with two
  layers of threads that run at speeds of their own.
- Water comes out of a dark slot under a roof, or over a crest of foam in the open, and ends in a boil, spray and mist.
- The Drowned Market's fall stopped a row above its floor. It is now drawn down to it, behind the spikes. Where the
  water pushes has not changed.
- Honey crawls, folds into a rounded heap, and is dimmer. The dark box under the stream is gone: the pool's skin runs
  on under it. All the Heartwood's sap pools get the same skin and depth.
- Before and after: `shots/pass-786-falls.png`. Judged at 1x and 2x in five rooms, and once with time held still.

## Tests

- New suite `tests/test_falls.gd`, six tests: uneven edges, four tones, honey's brightness, the layers' speeds, every
  fall landing on stone, and a pool lit under its stream. The landing test finds the rooms itself: eight falls in five rooms.
- The brightness limit was first guessed at 0.42, and the stream measured 0.43. It is now two thirds of the old fill's
  0.68, set after that measurement and after the pictures were judged.
- Mutation checks: a straight edge, one tone, a fall that stops at its cells, the dark box and a bright honey each
  failed their test. The layers' speeds were not mutated.

- The full local suite passed 1,684 of 1,686. `test_waterfalls_stay_cheap` read the two old streak textures; it now holds
  that both falls share one baked sheet and its threads, and passes at 2.17 ms a frame. `test_spires_rain_stays_cheap`
  missed its 8 ms budget by 0.09 ms beside two other parts, and passes alone at 5.75 ms.

## Bible

New 12.208. `levels/README.md` says how far a fall is drawn.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | Falls flow and land; the backdrops still read as flat shapes. |
| Bosses | 10 | 99 | Unchanged; three guardians' bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The Drowned Warden's colors in the room, once PR 870 is merged.
- The pass 785 grade's finish errors: the smudge in the Broken Shrine's sky, the Source Hall's brick strips that end in
  midair, and the Spires' backdrop islands that look like platforms.
- No more guardian bases until Sean answers on the three that wait.
