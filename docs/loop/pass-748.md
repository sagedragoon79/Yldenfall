# Pass 748: nothing of the storm goes through the stone

Date: 2026-12-17. No new notes from Sean (the four in `workbench/notes.json` are all answered or
waiting on him). His standing item of 2026-12-10 is the queue's first and this pass takes its next
turn: **Skyrend** (`-- --practice=7`), for the third round. Guardian art is still blocked at the
limit of three bases waiting on his OK (the Drowned Warden, the Marsh Hag Matriarch and the Bark
Knight Captain), so this is mechanics and readability. No PixelLab generations or Autosprite
credits were spent.

## Audit

This round's ask, set by pass 741: **is there a place in the arena - a corner, a wall, a ledge's
end - where the answer the fight is built on has no room to be played, and does anything there
answer it instead.**

The Roost's three islands are solid cloud-stone, and each of them roofs a pocket of floor: cols
6-14 and 45-53 under the side islands, 64 px of headroom; cols 25-34 under the middle one, 112 px.
A hero can walk into any of them from either side along the floor. Open pass 731 note: *under a
side island the dive still comes down through the stone.*

Measured in the sealed arena, the hero standing still on the floor in the west pocket (x 152,
y 416) through a whole move of each kind:

| What the roc has | Where it goes | Does it reach a hero in the pocket |
| --- | --- | --- |
| Feather volley | a fan from wherever it circles, at his middle | No: a feather dies on stone, and the island is over his head |
| Dive bomb | `ground_under(target)`, the ground under *him* | Yes, through the island: 3 frames with its body inside the stone, 35 off him |
| Storm bolt (phase 2) | the tallest point | No: standing low, it takes a conduit |
| Gale (phase 3) | the open lane nearest him | No: both lanes are clear of the islands |

So one thing of four reached him, and it reached him by flying through a floating island. A hero
who understood the arena got a near-rest for free, and the one move that answered it was a lie.

## The fix

**The stoop ends on the first cloud-stone down its own column** (`Skyrend.stone_above`,
`stoop_ground`, `stoop_end`, `stoop_mark`). Until now the stoop asked for the ground under the
hero and drove to it whatever stood between. Now it asks its own column, from the arena's top
down, and lands on whichever comes first - the stone, or the ground under him. Planks are not
stone: a walkway does not stop a storm, so a hero on a landing is stooped at exactly as pass 731
set it, and only the three islands roof anything. The column is read once and kept
(`_stone`), since the mark asks for it every frame it is drawn.

**Finding him under stone, it throws instead** (`throw_point`, `volley_seek`, `_choose`). The
stoop cannot be played at a sheltered hero, so if it simply kept choosing one the pocket would
become the rest it already nearly was. It comes over the open mouth of his shelter - a tile past
the island's lip, on the side it is already on - drops down that lane to the floor, and throws
there. The drop is two-legged, across at its circling height and then straight down the open
lane, so it crosses no stone either; it costs nothing to touch while it drops, as a climb away
from a dive does, because the drop arrives beside him with no blow in it yet. It cries low as
it comes down the lane and screeches as the wings go wide at the mouth, so the move is heard
twice before it is thrown (`test_every_attack_tell_and_strike_has_a_sound` caught the silent
arrival).

**The fan it throws in is flat and tight** (`SHELTER_FAN`, 0.3 of the usual 0.22 rad, aimed
level). The ordinary fan spends four feathers of five on the stone above and the floor below; a
level fan runs the pocket.

Measured again, same spot:

| | Before | After |
| --- | --- | --- |
| Its body inside the island during a stoop | 3 frames | 0 |
| Lowest it comes down the pocket's column | y 390 (floor 416) | y 294 (the island's top, 320) |
| A hero under the roof, standing still through a stoop | lost 35 | lost 0 |
| What it chooses at a hero in the pocket, phases 1, 2 and 3 | dive, dive, gale | the throw, in all three |
| A hero standing still through the whole throw | lost 0 | struck |
| Walking out of the pocket from the drop's first frame | - | clear, and out from under the island |
| Facing the throw with the shield up | - | clear |
| A hero on an island's top (pass 731) | marked, struck, a step either way clear | unchanged |

In a pocket 64 px high a 54 px hero has 10 px to jump in, so the jump that answers the stoop has
no room there: what answers the throw is the shield, or leaving while it drops. Both were played
with the real controller.

`test_the_storm_never_comes_down_through_the_cloud_stone` (26 checks) holds all of it, and maps
the roofed floor tile by tile. Mutation-checked twice: with nothing counted as sheltered, 10
checks fail and the two standing ones report the old fight exactly (`lost 0` standing still in the
pocket, `lost 35` walking out of it); with the stoop ignoring the stone, 4 fail with the old
numbers (3 frames inside the island, lowest y 390, lost 35).

Two older tests stood the hero at col 8, in the west pocket, as their idle spot, and one stood him
at x 480, under the middle island; those are now the throw's ground rather than the stoop's, so
each starts on open floor (col 16, col 40). The stoop-mark test of pass 731 dropped its two "floor
under an island" rows - that ground is not the stoop's any more - and gained two open-floor rows
in their place.

## By eye

`shots/skyrend-shelter-throw.png`: the roc down on the cloud-stone at the pocket's east mouth,
wings thrown wide and sparking, the hero small in the dark under the island, and the fan about to
run level between them. The workbench gets it as `fights/skyrend-shelter-throw-tell.png`, beside
the `skyrend-dive-tell` of pass 731.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged outside the Roost. |
| World and level design | 15 | 99 | Unchanged. No tile moved; the three pockets under the islands are part of the fight now instead of a place to stand out of it. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer and three guardian bases wait on his OK. The throw is drawn with the parts it already had, in a pose of its own. |
| Bosses | 10 | 99 | A titanic bird stopped flying through solid stone, and the shelter that made cost it nothing now costs it a weapon. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | The throw has two cries now: a low one as it drops the lane, the wings-wide screech at the mouth. |
| Stability and performance | 5 | 99 | The stoop's column is read once per column and kept, where the mark asked for it every frame. |
| Story and world | 5 | 99 | Unchanged, and truer: the elves built the islands, and the storm does not pass through them. |

Weighted: 98.8.

## Next

The standing guardian item's third round goes on with **Thane Vorrund** (`-- --practice=8`): play
him on the new movement, fix what the jump and the one-wall rule break in his hall, sharpen one
attack's tell or pattern, and ask this round's question of him. Open for Vorrund from pass 714:
the fallen king is drawn upright. Open for Skyrend after this pass: the coming over has no sound,
and the throw from a pocket's mouth has no mark on the floor - a line of storm light down the
pocket from the tell's first frame would say how far the flat fan carries, as every other aimed
move of this round's guardians now does.

Still first among the things this loop knows and has not done:

- **The 100 ms design budget** (pass 746): every room loads in 113 to 435 ms against a budget of
  100 (14), held only by a 500 ms test ceiling. With it, the floor shade's 27,265 rects in the gym
  and `_deep_solids()` / `_haunch_cells()` rebuilt three and five times in one `Room.build`.
- **Waiting on Sean**, unchanged since pass 740: whether the master palette grows a 13th ramp of
  cool neutrals (96 -> 104), so the far and ridge backdrop layers can be posterized as the grade
  asks. `shots/haar-far-posterized.png` is the evidence.
- Otherwise the pass 738 grade's list in its order: pixel density; the hero's silhouette; the
  three-band value policy; the corridor layouts; the tilesets' corners; the shared outline and face
  rule; the lighting's direction; the hue monotony; the shop's icons; and the foreground occlusion
  layer. Still open from pass 733: `fights/likeness-heavy-tell.png` and `fights/vorrund-leap-tell.png`
  frame both actors in the bottom fifth of a crop clamped to a tall room's top.
