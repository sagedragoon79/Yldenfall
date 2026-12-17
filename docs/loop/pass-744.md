# Pass 744: the ceiling over the only answer

Date: 2026-12-17. No new notes from Sean (the four in `workbench/notes.json` are all answered or
waiting on him). His standing item of 2026-12-10 is still the queue's first and this pass takes
its next turn: **Durgan** (`-- --practice=4`), for the third round. Guardian art is blocked at the
limit of three bases waiting on his OK, so this is mechanics and readability. No PixelLab
generations or Autosprite credits were spent.

## Audit

This round's ask, set by pass 741: **is there a place in the arena where the answer the fight is
built on has no room to be played, and does anything there answer it instead.**

Durgan's answer is not a dodge, it is a blow. The hull lets only a quarter of a side blow through;
the exhaust stacks and the cockpit are on top, so the fight is won by bouncing down the Delver's
Pick on them (bible 8.2, `test_the_stomp_is_walked_out_of_and_the_hull_bounced_on`: four strikes
from one jump, without touching the floor or the hull). The arithmetic of the lift is against it.
The two hanging ledges hang 96 px over the floor; the hull is 46 px tall, so its stacks stand
50 px under the planks; and a held pogo bounce throws the hero about 68 px up. He goes through.

Played with the hull standing under a ledge, the chain the fight is built on is not shortened, it
is ended:

| Where the hull stood | Strikes landed in one jump | Where the hero finished |
| --- | --- | --- |
| x 320, the open middle | 4 | in the air over the stacks |
| x 128, under the west ledge | 1 | on the west ledge, 96 px up |
| x 200, under the west ledge | 1 | on the west ledge |
| x 512, under the east ledge | 1 | on the east ledge |

One strike is 8; four are 32 against 260 of health. And the ledges are not a corner of the arena:
they cover 320 px of the 608 px floor, over half of it, and the hull walks after the hero, so it
spends much of the fight there. The hero was not killed there and was not pinned - he was simply
charged a trip up and back down for an eighth of the damage, with nothing on screen to say why.

## The fix

**The hull makes its stand clear of the hanging planks** (`Durgan.out_from_planks`,
`PLANK_CLEARANCE` 12, the hero's own width, measured on the hull's middle, where he lands). A walk
that starts under a ledge carries the machine out into the lift's open middle, the nearer way,
with the drill leading, however many walks that takes, before it rears or spins up. Toward a wall
is no way out, so under the west ledge it always walks east and under the east one always west,
and the floor it attacks from is x 220 to 420. A walk that cannot get clear inside 4 s
(`CLEAR_GIVE_UP`) attacks anyway, so planks that leave no open floor can never hold a fight still.

Nothing else moves. No tile changed; the ledges are the hero's, for climbing and for standing a
charge out, and they keep every property passes 710 and 728 gave them. What answers a hero who
stays under one is what answered him before, and is now the point of standing there: the stomp's
wave runs along the floor under the planks, the charge crosses the whole lift, debris falls on
him, and the dive comes down **through** the planks onto the spot he is standing on and buries
itself there, where a side blow lands in full because the drill is stuck. The cost of living under
a ledge is that he cannot bounce; the cost of leaving it is that he must come to the middle.

**The stomp answers a hero who keeps under the planks.** The first cut of the fix broke the
fight for a hero who stands where the hull will not come: it could never close inside the stomp's
90 px, so it only ever charged, and `test_every_guardian_tell_is_heard_as_it_starts` caught it -
a 25 s fight in the lift never reached `slam_tell` at all. It now rears wherever it stands when
the hero is under the planks, as it already did when he is on a ledge (pass 728), and its wave
runs the length of the floor to him. Never two stomps running, so a charge follows each one.

**The stomp's crack runs up to the planks it shakes** (pass 728's open note, which asked what
joins the hull's slam to the far ledge). From the tell's first frame a post of light climbs from
the floor to each ledge's outer end, a quarter of its height for each beat of the wind-up, whole
as the stomp lands and thrown white with the bar along the planks. It is drawn at the ledge's own
end and not at the wall: tried at the wall it was hidden behind the lift's barred gates for its
bottom two thirds (`shots/durgan-stomp-crack.png` is the frame that reads).

## Tests

- `test_the_hull_makes_its_stand_clear_of_the_planks` (new, 51 checks): `out_from_planks` reads
  the ledges off the room and points to the open floor from seven places under them and to nothing
  from three in the middle; a walk started at x 60, 128, 200, 512 and 584 clears the planks inside
  the give-up and is still walking when it gets there, and the attack it then chooses is made from
  open floor; driven out from under either ledge the hull is bounced on four times over and the
  hero is never set down on the planks; and a hero who stays under the west ledge is answered - the
  dive comes down on him through them and is cut in full where it buries itself. Standing on the
  floor under either ledge it rears to stomp whatever the distance and charges next, while in the
  open middle the old rule holds: stomp inside 90 px, charge past it.
- Mutation check. With the clearing walk never taken (`if false and out != 0.0 ...`) the new test
  fails 6 of its checks: the hull stomps and charges from under both ledges, and the bounce
  chain ends after one strike with the hero standing on the planks.
- `test_the_stomp_shakes_a_hero_off_the_ledges` (pass 728) keeps its last check and moves it: the
  hero it stood on the floor 192 px off was standing under the west ledge, where the hull now
  stomps on purpose, so the check that a distant hero on the floor is charged at is made on open
  floor. Everything else in it is untouched.
- The suite's other Durgan tests are unchanged and pass: the 48 ways the ledges are climbed, the
  charge jumped or stood over, the buried drill harmless and cut from floor and ledge, the stomp
  walked out of, the dive stepped out of, and the ledge shake of pass 728.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged outside the lift. |
| World and level design | 15 | 99 | Unchanged. The ceiling is the room's, and no tile moved: the machine keeps out from under it. |
| Art cohesion | 15 | 98 | Unchanged - the backdrops still wait on Sean's palette answer and three guardian bases wait on his OK. |
| Bosses | 10 | 99 | On over half the lift's floor the blow the fight is won with landed once instead of four times and put the hero on a ledge. It lands wherever the machine stands now, and the stomp is joined to the planks it shakes. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. The crack rides the stomp's own tell heave. |
| Stability and performance | 5 | 99 | Unchanged - eight rects more, on one guardian, during one tell. |
| Story and world | 5 | 99 | Unchanged. A mining engine that will not fight under a hanging plank reads as a mining engine. |

Weighted: 98.8.

## Next

**Waiting on Sean**, unchanged since pass 740: whether the master palette grows a 13th ramp of
cool neutrals (96 -> 104), so the far and ridge backdrop layers can be posterized as the grade
asks. `shots/haar-far-posterized.png` is the evidence, and until it is answered the grade's second
defect cannot be closed.

The standing guardian item's third round continues: **Gloamweaver** (`-- --practice=5`) is next,
whose open notes from pass 729 are that a hero who slashes without pause on the high ledge cuts
every web, that the drop falls through him for her touch rather than the landing's 20, and that
the ride, the limp fall and the shiver have no poses of their own. The ask stands as passes 741 to
743 set it, and this pass adds one: **where the answer is a blow and not a dodge, does the ceiling
over the guardian leave room to make it.**

Still open for Durgan, considered and left alone this pass: the dive's ring is on the floor while a
hero on a ledge is missed (pass 728). That is deliberate - the hull dives through the planks, and
pass 728 made the stomp the answer to a hero on a ledge - so the dive is not the blow that should
chase him up there. Still open for the Foreman: its sprite stands 67 px wide over a 34 px body, a
second falling rock can hang 40 px from the hero's, and the thrown boulder has no landing mark.

Otherwise the pass 738 grade's list in its order: pixel density; the hero's silhouette; the
three-band value policy; the corridor layouts; the tilesets' corners; the shared outline and face
rule; the lighting's direction; the hue monotony; the shop's icons; and the foreground occlusion
layer. One small mechanical item is still open from pass 733: `fights/likeness-heavy-tell.png` and
`fights/vorrund-leap-tell.png` frame both actors in the bottom fifth of a crop clamped to a tall
room's top.
