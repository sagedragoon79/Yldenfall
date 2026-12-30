# Pass 842: the shop is painted

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 841 grade names the shop panel the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The frame | two flat lines and gold brackets, on every menu |
| The keeper | a head drawn in code, unlike the painted person behind the stall |
| The ware | its 28 texel icon at three times its size, on a dark, empty panel |
| The flat yellow slab | Amberlee's hardened sap: one bright tile, repeated |

## Fix

- **Every menu wears a carved wood frame** with gilded oak leaves in its corners.
- **21 painted keepers**, each made from their own sprite.
- **32 painted wares**, on a counter with the trade's own shelves behind it: arms, goods or charts.
- **Nine icons** (armor, shields, the Life Fruit, the Barkbalm) are their paintings made small.
- **Hardened sap is one painted pool**, in every Heartwood room that has it.

PixelLab: 615 generations (subscription). No credits. The first frame was too wide for the smallest menu and was taken again; everything else was kept at the first try.

Before (above) and after: `shots/pass-842-shop.png`.

## Tests

- New in `tests/test_shop_pictures.gd`: a ware stands whole on its shop's counter, the frame closes round every panel and stays on the screen, and hardened sap is one picture.
- New in `tools/art/test_tilegen.py`: every picture is what its script makes, with no key left on it.
- Changed: the portrait's place, and a chart no longer stands in the middle of the counter.
- Mutation checks: a ware off the counter's top, a ware cut by a low room, a gap in the frame, a frame that runs off the screen, and the same sap in every cell each fail a check.

The result of the local suite is in the pull request.

## Bible

New 12.265; pointers from 12.44 and 12.93. `CLAUDE.md` names the new scripts.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The menus match the painted world; the HUD's plate and the minimap don't yet. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Painted mid-distance structures behind the action: the Warden's hall, the Boughs, the plaza's sky.
- Hits with force: directional debris, a heavier impact shape, a brief light on the ground.
- The HUD's plate and a smaller minimap in the menus' wood and leaf.
- Busts for everyone who talks, in the dialogue box.
- The crude black lumps along the bottom of the Tower and the Spires.
