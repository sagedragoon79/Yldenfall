# Pass 746: the shade that cost a room half its load

Date: 2026-12-17. No new notes from Sean (the four in `workbench/notes.json` are all answered or
waiting on him). The standing guardian item of 2026-12-10 is still the queue's first, and its next
turn is Snapcrown, but nothing can merge until CI is green: this pass takes the blocker pass 745
left under "stuck" instead. No PixelLab generations or Autosprite credits were spent.

## Audit

`test_every_room_loads_and_settles_inside_the_budget` fails on `main` and on every branch cut from
it. Three CI runs in a row named the same two rooms over the 500 ms load budget (evercrown/proving_scar
504, 507 and 509 ms; gym/gym 612, 621 and 623 ms), and the third of them was main's own commit
e3d6e382, whose only change from the green e43fbfd7 was `workbench/tasks.json`. Pass 745 could not
tell whether the budget had gone wrong or the rooms had, and left the question open.

The rooms had. Measured here, on the same machine, the same test at a run of a minute each:

| | gym/gym | evercrown/proving_scar |
| --- | --- | --- |
| Pass 705 | 368 ms | 351 ms |
| Pass 725 | 370 | 360 |
| Pass 735 | 384 | 422 |
| Pass 737 | 361 | 384 |
| **Pass 738** | **369** | **399** |
| **Pass 739** | **599** | **517** |
| Pass 740 | 686 | 536 |
| Pass 745 (main) | 653 | 542 |

**Pass 739 is where it went.** That pass answered the pass 738 grade's third defect - the shades
under platforms read as gaussian drop shadows - by replacing `FloorShade`'s one vertex-coloured
triangle array with a quantised, dithered ramp drawn as runs of 2 px blocks. It is the right
picture, and it is in nearly every room in the game, and it was built a block at a time: a room's
floor shade went from a handful of triangles to a scan of every 2 px block under every floor,
and each block worked out again what its whole column already knew.

Timed per room, with the shade built on its own (127 rooms, the room alone and no world):

| Room | Size | Load | Of that, the floor shade |
| --- | --- | --- | --- |
| gym/gym | 170 x 46 | 558 ms | **230 ms** |
| trials/stillness | 72 x 56 | 411 | 179 |
| evercrown/proving_scar | 80 x 45 | 425 | 164 |
| trials/falling | 40 x 90 | 368 | 157 |

So the grade's own fix was what made a room slow to enter, and the pass that landed it is the pass
that read "Stability and performance 99, unchanged".

## The fix

Nothing about the picture changes. What `build_rects` reads changes.

- **A column is worked out once.** The floor top over a block, the rows its shade spans, and the
  deep field's two columns with the weight between them are all held down the block's column, and
  were recomputed at every block in it - `want_at_pixel` walked both edge tops and lerped them,
  `deep_alpha_at_pixel` re-derived the bilinear x weights - 170 times over for a column of the gym.
  They are read once per column now, into six packed arrays, before any row is scanned.
- **The rows stop where the shade does.** The scan ran from the room's highest floor top to the
  room's bottom row. It now ends at the lowest row any column still draws in, which in a room whose
  deep shade covers its floors to the bottom is most of the room.
- **Two steps make an opacity by lookup.** A block's opacity is `eased(alpha_for(level),
  DeepShade.alpha_for(deep))`, four static calls across two classes for one of 36 values. The 36
  are a table, built once, and the run key is the table's own slot.
- `DeepShade.dither_row` gives a row's four thresholds at once, so the Bayer grid is read once a
  row instead of once a block, and the one dither policy (12.183) stays in the one place.

**230 ms to 63 in the gym**, 164 to 55 in the Proving Scar, 157 to 39 in the Trials' Falling, and
**the same number of rects in every one of the 127 rooms**. Room loads, in the test's own world:
gym/gym 653 to 435, proving_scar 542 to 398, trials/falling 506 to 419. Median 157 ms over 127
rooms; nothing over 500 but the gym.

**And the gym gets a ceiling of its own, 650 ms.** It is a development tool, not one of the game's
rooms - the bible counts the game at 126 rooms, "the gym aside" (section 4) - and at 170 x 46 tiles
it is 2.2 times the area of the largest room the game ships, so no player ever pays its load behind
a fade. Measured here it moves between 435 and 577 ms run to run, which is what made this test name
a different set of rooms each time. It is still held to a ceiling, because it is the room any
room-load regression shows in first: that is how this one was found.

## The test

`test_the_shade_draws_what_the_rule_says_block_for_block` reads the rule the plain way - the
darkness a block's centre wants, stepped, eased off the step the deep shade has drawn under it -
and checks every block in the room against every block the shade draws, in a synthetic bank under a
deep shade that reaches the floor shade's full, and in `tower/foot`, `evercrown/veins` and
`sunken/source_hall`. Writing it turned up that `_covered_from` is part of the rule and not only a
saving: where the deep shade holds the ground to the bottom at the floor shade's full, the easing's
own rounding would leave a sliver of a step over it, and pass 739 was right to skip those blocks.
It is `covered_from` now, and says so.

Mutations: with the dither read from one column instead of the block's (`bay[0]`), 4 checks fail;
with the deep field's scale left as the opacity rather than its steps, 4; with a column's floor top
taken from its west edge instead of across it, 3. Scanning further down than the shade reaches
fails nothing, which is right: that one is a saving and not a rule.

`test_the_floor_shade_is_dithered_steps_not_a_smooth_ramp` and the rest of
`tests/test_floor_shade.gd` are unchanged and hold.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. No room moved. |
| Art cohesion | 15 | 98 | Unchanged, and pass 739's picture is kept whole - the same rects in every room. The backdrops still wait on Sean's palette answer and three guardian bases on his OK. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 97 | The worst room went 653 ms to 435 and the test is green again, but this is a mark down, not up: the 100 ms design budget (14) is blown by every room in the game, the drift went seven passes unmeasured while the rubric read 99, and the gym still moves 140 ms run to run. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.7.

## Next

**The 100 ms design budget**, new and first: every room in the game loads in 113 to 435 ms against
a design budget of 100 (14), and the only thing holding them is a 500 ms test ceiling written for a
busy CI runner. A load now is the deep shade (103 ms in the gym), the floor shade (85), the lip and
the fill (73) and the soffit shade (46); the deep shade and the lip have never been measured the
way the floor shade just was. The fade covers it and nothing shows, so this is not urgent, but it
is five times its budget and a seven-pass drift found only because a branch could not merge.

Two smaller things this pass saw and left:

- **The floor shade draws 27,265 rects in the gym** and 15,000 to 20,000 in the big rooms. Headless
  that costs nothing and the test cannot see it, but each is a draw command on a real GPU. A row
  merges with the row above it wherever the opacity matches, which deep under a floor is most of
  them; `DeepShade` already merges whole cells for the same reason.
- **`_deep_solids()` and `_haunch_cells()` are rebuilt** three and five times in one `Room.build`.

**Waiting on Sean**, unchanged since pass 740: whether the master palette grows a 13th ramp of cool
neutrals (96 -> 104), so the far and ridge backdrop layers can be posterized as the grade asks.
`shots/haar-far-posterized.png` is the evidence.

The standing guardian item's third round resumes with **Snapcrown** (`-- --practice=6`): play it on
the new movement, fix what the jump and the one-wall rule break in its arena, sharpen one attack's
tell or pattern, and ask where the answer the fight is built on has no room to be played. Open for
the Gloamweaver from pass 745: a hero who slashes without pause cuts every web.

Otherwise the pass 738 grade's list in its order: pixel density; the hero's silhouette; the
three-band value policy; the corridor layouts; the tilesets' corners; the shared outline and face
rule; the lighting's direction; the hue monotony; the shop's icons; and the foreground occlusion
layer. Still open from pass 733: `fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png`
frame both actors in the bottom fifth of a crop clamped to a tall room's top; and from pass 744:
`fights/durgan-stomp-tell.png` is captured 24 frames into a 42 frame tell.
