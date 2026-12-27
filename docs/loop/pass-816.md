# Pass 816: a room is no picture frame

**Why this pass.** No new notes from Sean, here or on the remote workbench. The first item of the queue, and the first defect of the last five
grades: "rooms are boxes cut out of black with borders of one width and ruler-straight lines (the Drift Well, the Heart Gate, the Taproot Vault)".

## Audit

| What | Before |
| --- | --- |
| Lit border | every tone followed the wall's edge at one distance: two tiles lit, black by seven, all round every room |
| Room shapes | the Heart Gate, the Drift Well and the Taproot Vault were rectangles, with one-tile walls and square corners |
| Rock past the room's edge | its tones ended in squares; the floor's shade stopped at the boundary on a ruled line |
| A door high in a wall | the ground under its sill counted as a floor, and stood as a dark strip down the frame |

## Fix

- **The lit rock reaches unevenly into the dark** (bible 12.238), by up to 4.5 tiles on a slow noise, in all eight wild zones.
- **The rock past the edge blends**, and the floor's shade and the soffit's no longer end there.
- **A cliff of twelve rows or more is a wall**, and takes no floor's shade.
- **The three rooms are vaults.** Doors, pickups, drift pockets and shrines are where they were. The Heart Gate's Shade Knight stands one row
  up, on a knoll.
- **Changed by eye**: the first swells were lifted to the brightest tone, which made slabs with stepped edges, and one lay under the floor.
  The dark strip was first eased by limiting its slope, which drew ruled diagonals down the Mine Shaft's walls.
- No PixelLab generations.
- Before and after: `shots/pass-816-no-picture-frame.png`.

## Tests

- `tests/test_uneven_rock.gd`: seven tests. A swell only ever lifts, no wild room has a border of one width, the town and the Trials keep theirs,
  the rock over a ceiling, a sill high in a wall, the floor's shade past the room, and the three vaults.
- `tests/test_tier_specks.gd`: the searched tiers follow the new rule.
- `tests/test_floor_shade.gd`: the block-for-block check read the deep field through its opacity and back, which tipped exact ties. It reads the
  field now, as the deep shade does, and its tolerance is unchanged.
- Mutation checks: no swell, light rock past the top, cliffs as floors, a shade that stops at the room, and the old Drift Well each fail a test.

The result of the full local suite is in the pull request.

## Bible

New 12.238.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Three rectangles are vaults; the Windloft, the Hag's Mire and the Heart Stair are still boxes. |
| Art cohesion | 15 | 98 | No wild room is framed at one width; the Evercrown's backdrop is still a pattern fill. |
| Bosses | 10 | 99 | Unchanged; three bases wait on Sean. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | One noise lookup for each cell of deep rock as a room loads; nothing per frame. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Hits: a broad tapered slash, a full white flash, a recoil pose, and no brown disc behind the hit.
- The Evercrown's backdrop: no hairlines, two or three painted planes, and one landmark a room.
- The rooms that are still rectangles: the Windloft, the Hag's Mire, the Heart Stair.
