# Pass 738: the Haar's lanterns light the road, and its fog pools

Date: 2026-12-16. No new notes from Sean. His standing item (2026-12-10) has now been round all
thirteen guardians twice, and pass 737 closed the second round: what each one left open is art,
not mechanics. So this pass takes the queue's first art item, which is also the independent
grade's first art defect and has been named in five grades running. No PixelLab generations or
Autosprite credits were spent: three guardian bases already wait on Sean's OK (the limit of
three), and nothing here touches a sprite. The grade itself follows the merge.

## Audit

The pass 735 grade (4.5, a stricter grader) puts it in one sentence: "lanterns cast circular
blobs over the art instead of lighting it, and the marsh road is a uniform grey-green fog (the
overlay item below, now its fifth grade)". Shot `haar/marsh_road` and `haar/lampwick` and both
are plainly true, and worse than the words:

- **Every lantern is a cold hole.** The pockets are pale blue-grey ovals punched out of the
  olive murk, each with a small warm flame in the middle of it. The thatch over the lantern, the
  iron arm it hangs from and the planks beneath it are exactly as dark inside the pocket as they
  are out in the fog. Nothing is lit; the murk has merely stopped.
- **The murk is one wash.** The same olive veil lies over the rafters, the far wall, the road
  and the water, at one value from the top of the room to the bottom.

Both come from the same place in `shaders/fog.gdshader`. A light's only effect was `clear`, which
subtracts opacity; and the thickness was `density * (1 - clear) * (0.85 + 0.15 * drift)`, which
out of every pocket is a near-constant veil over the whole screen. The fog had no way to be
brighter anywhere, and no reason to be thicker anywhere.

## What changed

Design bible 3.2 and 12.182; `shaders/fog.gdshader`; `scripts/world/fog.gd`.

- **A lamp burns a halo in the pocket it clears** (`GLOW_CORE`, `GLOW_ALPHA`, `lamp_color`).
  Brightest at the flame, spent at three quarters of the pocket's radius, stepped through the
  same ordered dither as the rest of the fog. In the core the murk does not vanish: it becomes a
  thin wash of lamplight over the art, so the lantern lays its light on the thatch, the post and
  the planks. The pocket's rim and its wavering are untouched.
- **The hero's sight is not a lamp** (`glow_from`). He is the first light the fog is given, and
  only the lights after him burn: his pocket clears the murk and lights nothing, as before.
- **The murk pools** (`POOL_SPAN`, `POOL_LIFT`, `floor_y`): all of its thickness along the room's
  floor, 86% of it 200 px above. The fog lies on the marsh instead of hanging in front of it.
- **And it drifts in banks** a room wide, carried with the rest of the murk, each bank both
  thicker and deeper in colour, so the fog has bodies in it.

Tuning: the first cut pooled much harder (74% over 120 px) and took the veil off the top third
of the room, which traded one defect for another the grade already names ("near-black filler
bands over and under each room"). The shipped numbers keep the room's overall thickness close to
what it was and spend the change on where the fog is, not how much of it there is.

The halo is light laid on what the lamp has cleared, not murk over it, so `visibility_at` is
unchanged and nothing in play sees differently: the lantern ghost, the Likeness and Gloamweaver
all read `clear_at`, which this pass does not touch.

## Tests

`Fog.lamp_glow_at`, `Fog.pool_at` and `Fog.thickness_at` mirror the shader on the CPU, as
`clear_at` already did, and two new tests in `tests/test_world.gd` hold them:

- `test_a_lamp_lights_what_it_clears`: the hero is the first light and no lamp, his pocket lights
  nothing, a shrine's glow burns at its own flame, its halo is spent at `GLOW_CORE` of the pocket
  while the pocket it clears reaches further, it falls off between, and the halo hides nothing.
- `test_the_fog_pools_along_the_floor`: the fog knows the room's floor, keeps all its thickness
  along it and `POOL_LIFT` of it `POOL_SPAN` px above and no thinner higher still, and out in the
  murk the road lies under heavier fog than the air over it.

Mutation-checked. `POOL_LIFT = 1.0` fails the second ("the road lies under heavier fog than the
air above it (0.88 against 0.88)"); `glow_from = 0`, which would make the hero's own sight a
lamp, fails three checks of the first.

Judged by eye at 1x and 2x in `haar/marsh_road` and `haar/lampwick`, each against a shot of the
same room before the change. Lampwick now reads as bible 3.2 has always described it and it never
looked: a string of warm pockets with dark between them.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | The grade's longest-standing art defect is answered, but it is one zone's overlay; three guardian bases still wait on Sean's OK. |
| Bosses | 10 | 99 | Unchanged. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | One more texture fetch and one more falloff per fragment; `test_fog_stays_cheap_in_every_haar_room` still passes with room to spare. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The independent grade follows this merge, and its result sets the order after it. Standing behind
it in the queue: old Hearthroot, which the grade has called a different game for six gradings
running and which is the first of pass 725's list; the backdrops' smooth airbrushed gradients,
which break the pixel grid the tiles establish; and the four zone palettes, which share almost no
hues or value structure. One small mechanical item is still open from pass 733:
`fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png` frame both actors in the
bottom fifth of a crop clamped to a tall room's top, so the capture scene needs a way to sit the
crop on the ground the actors stand on.
