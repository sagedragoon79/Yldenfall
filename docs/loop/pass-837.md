# Pass 837: a wall is not a ruled line

**Why this pass.** No note from Sean, here or on the remote workbench. It is second in the top item of the queue: the pass 836 grade says rooms are "cut out in ruler-straight verticals", plainer now that the walls flow. First on that list, larger small foes with one exaggerated feature each, redraws characters, and each new base waits for Sean's approval; this did not have to wait.

## Audit

| Edge of the ground | Before |
| --- | --- |
| Top | mounds and drapes since pass 627 |
| Underside | broken since pass 801 |
| Upright face | the tile grid, one straight line as tall as the room |

## Fix

- **`BrokenFace`**: the zone's own wall swells past the edge, in lips for grown walls and earth, in stepped piers for laid stone. Eight zones, no layout or collision changed.
- **Shallow where it matters**: by the open air across from it, and 5 px at most where a body stands.
- **Secrets**: a cover swells with its wall and fades with it.

Changed by eye: laid stone began as single blocks up to 6 px proud, which read as a comb of teeth. It stands in piers now. Shelf fungus on a wall was half covered, so the wall stays flat behind it.

Found by the test: a small pier could lose all its blocks, and two gaps ran together into 136 px of ruled wall.

PixelLab: nothing spent.

Before (above) and after: `shots/pass-837-broken-faces.png`.

## Tests

- New: `tests/test_broken_face.gd`.
- Mutation checks: a swell of 3 px, piers that vanish, piers with flat tops, full reach where a body stands, and a secret's swell off its cover each fail a test.

The result of the local suite is in the pull request.

## Bible

New 12.260.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | No upright edge is a ruled line now; the Haar still scatters tiles. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Small foes: 25 to 40% larger, one exaggerated feature and one accent color each. New bases need Sean's approval first.
- The Haar's walls, one large drawing, the last zone that scatters tiles.
- Backdrops of one value: three value bands, and a quiet area behind the path.
- The platforms' boards: a broken edge, thickness, visible joints.
- Skyrend's dive: a coiled pose, a bolder danger strip, thinner rain in the wind-up.
- The Everbloom avatar's base, for Sean's approval.
