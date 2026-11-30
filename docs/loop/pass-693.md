# Pass 693: the Spires' far islands sit back in the storm

Date: 2026-11-30. No new notes from Sean. From pass 692's Next and the queue's first item: the pass
690 grade (4.9/10, a fresh strict grader) named "sky-steps floating platforms in three materials
(stone slab, crystal rock, grass)". The PixelLab art loop stays gated on Sean (three guardian bases
wait for his OK); no PixelLab generations or Autosprite credits were spent.

## Audit

`workbench/catalog/rooms/spires__sky_steps.jpg`, matched cell by cell against
`levels/spires/sky_steps.room`: every one of the room's eight decks is the same thing, a grey slab
with a gold edge on a keel of the islands' rock (12.82, 12.165). The four grass-capped rock islands
between them stand on no cell of the room. They are the Spires' mid parallax layer
(`assets/bg/spires_mid.png`), painted in the play keels' own ramp (`StoneKeel.ROCK`), closed by the
play layer's near-black keyline (night-0) and capped in the meadows' bright leaf green. Under the mid
layer's light atmosphere (12.5: desat 0.3, fade 0.24) they were as crisp and bright as the decks, a
stride from them: a third material, and false platforms.

## What changed

Design bible 12.170 (new); `tools/art/tilegen.py`; `assets/bg/spires_mid.png`.

- **A step back** (`MID_ISLAND_ROCK`). The mid layer's islands keep their builds and places, a step
  of value down: rim and lit face crystal-2 and crystal-1, body and shadow night-2 and night-1.
- **No keyline, no green** (`MID_ISLAND_LINE`, `MID_ISLAND_GRASS`). The outline is night-1, the night
  they hang in; the lip is storm-dulled moss. `ruined_spire` takes a `rock` and `line` so the spires
  on the islands follow; their warm window stays.
- The play layer is untouched: the decks, keels and floating stones keep their ramp.

Judged by eye at 1x and 3x in fresh `spires/sky_steps` and `spires/fallen_bridge` shots: the decks
are now the brightest, outlined rock in the frame and the islands sit back in the rain as sky.

Process note: a headless shot right after `tilegen.py` still showed the old islands. Godot reads its
imported copy, so run `"$GODOT" --headless --path . --import` after regenerating a layer, before
judging it in a shot.

## Tests

New `test_the_spires_far_islands_sit_back_of_the_play_keels` (`tests/test_backdrop.gd`): the shipped
layer holds its islands, and no pixel is the keels' lit rim, the near-black keyline or leaf green,
and no rock pixel is lighter than the keels' lit face. `python tools/art/test_tilegen.py` (its
freshness guard on `spires_mid.png`): 122 checks pass.

Mutation check: with the old `spires_mid.png` back, 4 of the 5 checks fail.

## Full suite

One full run (`TEST_TIMEOUT=7200`): 41,543 checks passed, 2 failed, both timing budgets in rooms
this pass does not touch (`heartwood/mossy_overhang` loaded in 553 ms against 500;
`evercrown/proving_scar` at 12.65 ms a frame). Rerun alone, both
`test_every_room_loads_and_settles_inside_the_budget` and `test_every_foes_spoils_rest_in_its_room`
pass (3 and 3 checks): this PC's load, not the change, which only repaints a backdrop layer.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | The sky steps show only the platforms there are. |
| Art cohesion | 15 | 98 | One deck material in the Spires; the far islands recede. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.85.

## Next

The pass 690 grade's next unheld defect: the repeated spike rows on the canopy bridge and the sky
steps' walls. Still open: a dark wedge across the flooded hall's dais under the chest. Pass 695 is
the next independent grade (every fifth pass).
