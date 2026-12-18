# Pass 747: the perch the fight could not reach

Date: 2026-12-17. No new notes from Sean (the four in `workbench/notes.json` are all answered or
waiting on him). His standing item of 2026-12-10 is the queue's first and this pass takes its next
turn: **Snapcrown** (`-- --practice=6`), for the third round. Guardian art is blocked at the limit
of three bases waiting on his OK (the Drowned Warden, the Marsh Hag Matriarch and the Bark Knight
Captain), so this is mechanics and readability. No PixelLab generations or Autosprite credits were
spent.

## Audit

This round's ask, set by pass 741: **is there a place in the arena - a corner, a wall, a ledge's
end - where the answer the fight is built on has no room to be played, and does anything there
answer it instead.** Pass 744 added: where the answer is a blow and not a dodge, does the ceiling
over the guardian leave room to make it.

The Crown-Leaf has four perches: two low planks 96 px over the leaf (cols 14-18 and 41-45, feet at
y 224) and two high ones at the walls (cols 1-7 and 52-58, feet at y 176). Pass 712 proved a hero
can reach all four and that none of them is a rest, because the seeds find him within 20 s. What it
never asked was what the fight itself does while he is up there.

Measured in the sealed arena, the hero standing still on the east low perch (x 700, y 224) through
a whole whip, and the plant scuttled in under him in phase 3:

| What the Bloom has | Where it goes | Does it reach a hero on a perch |
| --- | --- | --- |
| Bite | `_bite_target`: the leaf's surface, `floor_y() - 22` | No, in any phase or at any range |
| Vine whip | a flat run along the leaf at `floor_y() - 14` | No |
| The tip's crack at the bud | 80 px up off the leaf | No: the low perches stand at 96 |
| Seed spit | arcs at the hero | Yes |
| Brood | Mothlings, phase 2 on | Yes |

So two of the Bloom's three moves, and the only two the fight is built on, fell under his feet. A
hero who stood on a perch and did nothing lost **nothing at all** to a whole whip, and in phase 3
the plant walked up under him and bit the empty leaf. Both answers the vine names - the Stride into
the lash, the step out past the bud - had nothing to be played against. The seeds were the fight.

## The fix

**The vine climbs to the perch he stands on** (`Snapcrown._aim_whip`, `whip_rects`, `hero_ledge`,
`ledges`). While the runner is aimed, if the hero is standing on one of the leaf's planks, it goes
up: out along the leaf to the plank's near edge, up its near face, and out along its top to the
bud. The lash follows that path at the same `WHIP_SPEED`, strikes only as far as it has come
wherever on it that is - flat run, riser or top run - and its tip cracks off the plank's own top
instead of the leaf's. The runner through the tell still hurts nothing, and still follows him until
`WHIP_LOCK`, so stepping off the plank during the tell sends the vine back down to the leaf.

**The bud goes to the plank's far edge, not just past him.** The first build held the bud
`WHIP_PAST` past his far side, as on the leaf, and that made the perch unplayable in the other
direction: on an 80 px plank a bud 24 px past him leaves no room for the step out past it, and the
crack's 32 px hook covered the ground he would drop through, so the Stride was the one answer left.
Running the vine the whole plank puts the bud at a fixed place - the end - and gives the perch both
of the leaf's own answers back: a jump over the flat top lash short of the bud, and a stride into
its head as it comes over the lip. Standing at the bud, the plank's far end, the crack takes him,
exactly as standing at the bud does on the leaf.

**A perched hero is never bitten** (`hero_above_leaf` in `_choose`). The jaws fall on the leaf and
nowhere else, so what stands over it is the vine's however near the plant comes. This matters only
in phase 3, where the uprooted Bloom walks in under a perch and was choosing a bite that could not
rise.

Measured again, same spot:

| | Before | After |
| --- | --- | --- |
| Standing still on the east low perch, one whip | 0 lost | struck |
| Standing still on the west high perch, one whip | 0 lost | struck |
| Phase 3, plant at 660 under the perch, six choices | 6 bites, none reaching | 0 bites |
| Jump short of the bud, from x 690 | - | clear |
| Stride into the lash over the lip | - | clear |
| Standing at the bud, the plank's end | - | struck |

`test_the_vine_climbs_to_the_perch_he_stands_on` (27 checks) holds all of it. Mutation-checked by
making `hero_ledge()` return an empty rect: ten checks fail, and the two "standing still" ones
report the old behaviour exactly - `lost 0`.

## By eye

`shots/snapcrown-vine-climb.png` (the climbed runner through the tell) and
`shots/snapcrown-vine-climb-lash.png` (the lash on the riser). The ridge reads as one vine with two
corners in it: it runs the leaf, turns up the plank's face as a beaded column, and runs the top to
the pink bud at the far end, thorns along the whole of it. The workbench gets it as
`fights/snapcrown-vine-climb-tell.png`, beside the flat `snapcrown-vine-tell` of pass 730.

Also done here, from the queue (pass 744's note): `fights/durgan-stomp-tell.png` waits 36 frames of
the stomp's 42 frame tell, not 24, so the ledge bars and the wall crack are at full strength in the
picture.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged outside the Crown-Leaf. |
| World and level design | 15 | 99 | Unchanged. No tile moved; the four perches are now part of the fight rather than a place to stand out of it. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer and three guardian bases wait on his OK. The vine's climb is drawn with the parts it already had. |
| Bosses | 10 | 99 | A hero standing on a perch went from untouched by the whole fight to struck by its main far move, with both of its named answers playable there. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. The lash's reel plays as it does on the leaf. |
| Stability and performance | 5 | 99 | Unchanged - the plank run is read once per fight and cached. |
| Story and world | 5 | 99 | Unchanged. A climbing plant climbs. |

Weighted: 98.8.

## Next

The standing guardian item's third round goes on with **Skyrend** (`-- --practice=7`): play it on
the new movement, fix what the jump and the one-wall rule break in its arena, sharpen one attack's
tell or pattern, and ask this round's question of it. Open for Skyrend from pass 731: under a side
island the dive still comes down through the stone, and the coming over has no sound. Open for
Snapcrown after this pass: the lash is still a thin string of beads beside a cart-sized bulb (carry
the crack's hook weight down it), and the bite's tell says nothing of a jump being no answer.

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
