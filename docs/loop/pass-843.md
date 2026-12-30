# Pass 843: the Drowned Warden's hall is painted

**Why this pass.** No note from Sean, here or on the remote workbench. It is the top of the queue: the pass 842 grade names the Warden's hall and his wave tell the weakest frame.

## Audit

| What | Before |
| --- | --- |
| The ridge | mounds drawn as contour lines, on nothing |
| The mid layer | an arcade of flat bars, and weed that stood in the air of dry rooms |
| The far sky | steps that met in single-pixel grain, which read as speckle over the whole hall |
| His tell | a thin gold outline on the trident; the air and the water did not answer |

## Fix

- **The drowned halls of the first dwarves** stand behind all four rooms of the zone, in three planes.
- **Two broken piers** with the Ylden's roots stand nearer.
- **The far sky is still banks of mist**, with no grain.
- **Light gathers round his trident** (or his lamp) as a tell grows, behind him, and glitters on the water.
- **The water heaves at his waist** for the wave, the slam and the undertow.

No timing, reach or damage changed. PixelLab: 50 generations (subscription), no credits. Both pictures were kept at the first try. The halls were packed three times: first too low, so the aqueduct drowned, and with a violet cast.

Before (above) and after: `shots/pass-843-drowned-halls.png`.

## Tests

- New in `tools/art/test_tilegen.py`: the halls stand in three steps of value with their windows open and no key on them, the shipped layers are fresh, and still mist has no grain.
- New in `tests/test_warden_arena.gd`: the light grows with each tell round what it gathers on, the water heaves only for a blow out of the water, and both end with the tell.
- Changed: a hall's ridge is left out of the test that a ridge rests on the horizon, and the Sunken Spring's mid is no longer laid in courses by code.
- Mutation checks: the mounds put back, one value for every plane, the grain put back, a stale file, no heave, full light from the first frame, a thrust that heaves the pool, and the light at his feet each fail a check.

The result of the local suite is in the pull request.

## Bible

New 12.266; pointers from 12.14 and 12.209. `CLAUDE.md` and `docs/art/zone-prompts.json` name the halls.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Sunken Spring's backdrop matches its painted foreground; the Threshold's and Vorrhallow's don't yet. |
| Bosses | 10 | 99 | The Warden's tells light his hall. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The same fault behind the Threshold, Vorrhallow and Skyrend: backdrops cruder than what stands before them.
- Hits with force: one large directional burst and a stronger recoil.
- The plaza's blank sky.
- Busts for everyone who talks, in the dialogue box.
- The HUD's plate and a smaller minimap in the menus' wood and leaf.
