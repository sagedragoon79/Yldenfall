# Pass 844: Skyrend's wings, and the storm behind them

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 843 grade names Skyrend's dive tell the weakest frame.

## Audit

| What | Before |
| --- | --- |
| Its wings | an arm of cloud lumps, each ringed in ink, that read as beads; flat fans with one pale bar across every feather; no shoulder |
| The dive's tell | the wings held high: one more beat of the circle it flies |
| The ridge | small brick posts on a hill in smears |
| The near islands | six, of flat facets |
| The Roost's roof | four solid rows of plain brick over the fight |

## Fix

- **Each wing is one mass in three values**: a pale arm from a heavy blue shoulder, three rows of blue coverts, and dark blades that part like fingers.
- **The dive's tell is a pose of its own**: it bends to its mark, wings folded back over it, talons reaching down.
- **The elves' dead lightning-works** stand behind the whole zone in three planes, with haze between them and three windows still lit.
- **Three torn islands** drift nearer, a ruin on two of them.
- **The Roost's roof is broken into three bays** with the storm in them.
- The painters these replace are gone from `tilegen.py`, about 500 lines, with their tests.

Its design is the one it had, repainted by the same script, so no new base waits on Sean. No timing, reach or damage changed.

PixelLab: 50 generations (subscription), no credits. Both pictures were kept at the first try. The islands were first laid at twice their present size and hid the spires. The first fill ran down from the eaves and left dark bars under each roof.

Before (above) and after: `shots/pass-844-skyrend.png`.

## Tests

- New in `tests/test_skyrend_art.gd`: the dive's tell is a folded wing, and a wing keeps its three values with no pale bar across its blades.
- New in `tools/art/test_tilegen.py`: the lightning-works stand in three steps of value with the sky open between them, and the islands have no level top, no green line and no key on them.
- Changed: the shapes test expects the new pose, and the freshness test covers the islands too.
- Restated for the painted picture: the skyline's test that its spires are not all one pole.
- The suite's first run caught two real faults, both fixed: the darkest feather shadow was the ink's own color (12.217), and the islands wore the play layer's near-black outline (12.170). It also found the haze and the rock sharing one tone; the haze is violet now.
- Removed: the tests of the painters that are gone (the spire forms, the island builds and their light).
- Mutation checks: one value for every plane, the fill run down from the eaves, the old ridge and a level island top each fail. The first draft of the wing test passed on the old wings, so it now measures the pale bar: 4 to 17% of the old blades past the wrist, under 2% of the new.

The result of the local suite is in the pull request.

## Bible

New 12.267; pointers from 8.6, 12.98, 12.101, 12.170, 12.209, 12.216 and 12.228. `CLAUDE.md`, `docs/art/zone-prompts.json` and `docs/art/guardian-briefs.json` follow.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Spires' backdrop matches its painted foreground; the Threshold's and Vorrhallow's don't yet. |
| Bosses | 10 | 99 | Skyrend's two tells are told apart by outline alone. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The same fault behind the Threshold and Vorrhallow: backdrops cruder than what stands before them.
- Hits with force: one large directional burst and a stronger recoil.
- The plaza's blank sky.
- Busts for everyone who talks, in the dialogue box.
- The HUD's plate and a smaller minimap in the menus' wood and leaf.
