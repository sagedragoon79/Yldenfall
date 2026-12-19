# Pass 754: the hero plays in the fight pictures

Date: 2026-12-18. No new notes from Sean (the four in `workbench/notes.json` are answered or
waiting on him). The queue's first item is the pass 753 grade's first defect, and this pass takes
it: **"the hero is one stiff standing pose in every frame, mid-fight included - no swing, no arc,
no recoil, no weapon extended - so a damage number floats with nothing drawn that caused it."**
The grade's own note ended with the question this pass answers: "either the hero's own attack
frames are not reaching those shots or he has none worth showing." No PixelLab generations or
Autosprite credits were spent (expected cost: none).

## Audit

The grade set carried four fight frames, and all four were guardians' tells (the core's beam,
Vorrund's burst, Durgan's stomp, Snapcrown's vine). Looked at one by one, the grader was right
about every one of them, and three separate causes sat under the one defect:

1. **Every tell picture stood the hero still.** `capture_all.py` said so in a comment ("the hero
   only stands there, so the frame is the foe's wind-up and nothing else"), and the eighteen
   guardians' moments did the same, bar Gloamweaver's. A wind-up is the moment a player moves.
   The ten hit frames do show his swing, smear and spark; none of them was in the grade set.
2. **The captures loaded this PC's `user://settings.cfg`.** Sean has damage numbers on there (they
   ship off). In Vorrund's burst frame the hero had taken a blow some seconds before the picture
   (`--invulnerable` restores his health, it does not stop the hit), so a red 32 hung over a hero
   drawn idle: the "damage number with nothing drawn that caused it". Since the loop moved to this
   PC (2026-11-05) every picture has been taken with one player's options, not the game's.
3. **A new game's hero cannot answer.** He owns no shield and has not learned the Stride, so a
   guard or a dash pressed on his input draws his idle stance. Any fix to 1 needed this too.

## The fix

All in the capture; nothing in the game changed.

- **`--act=KIND[,left|right]` and `--act-lead=N`** (`workbench/capture/shot.gd`): once `--when`'s
  moment has come, the hero's answer is put on his own `PlayerInput` N frames before the picture -
  **jump**, **dash**, **guard** or **attack** - pressed once and held, with an optional lean. With
  `--when=tell`, whose frame is chosen by the tell's pulse, he acts as the wind-up starts. The
  move is the game's own (`Shot.act` only writes the input the pad would).
- **A dash is handed the Stride**, and **a guard picture wears a shield** (`--wear=small_shield`
  for ordinary foes, `--wear=large_shield` at a guardian).
- **`--hero`'s box stays on the ground he acted from.** The first attempt followed him up: Vorrund's
  burst showed him standing in the middle of the frame with the floor and the Thane's legs cut off.
- **The options are the defaults**: `Settings.path` is pointed at a file that is never written
  before the game loads them.
- **Every fight picture has an answer** (`capture_all.py`): the three foe tells and the roost tell
  guard; of the eighteen guardians' moments seven dash, five jump, three guard and two cut, and one
  is left alone on purpose - the Likeness's cut from behind, whose picture is of a hero held still
  (pass 750).

| Answer | Pictures |
| --- | --- |
| Dash | the Wyrm's geyser, Gnarlmaw's plunge, Skyrend's dive, Vorrund's leap and burst, the core's beam, the heart's burst |
| Jump | Durgan's stomp, Snapcrown's vine (both), the Warden's wave, the avatar's lunge |
| Guard | the Foreman's pound, Skyrend's sheltered throw, the Likeness's heavy, the roost tell, the three foes' tells |
| Cut | the Foreman under his rockfall, Gloamweaver's drop |

Judged by eye, all 29 fight pictures, on contact sheets and at 3x on the hero. The dash (the
crouched run and its afterimage), the guard (shield up, knees bent) and the cut (the smear) read
at 1x. The marks the tells draw are unchanged, since he acts after they are laid.

## What it did not fix

**The rising jump frame reads as his idle stance lifted off the floor**: legs together, arms at
his sides, no weapon in hand. The five jump pictures show a hero in the air, over the thing he is
jumping, and he still looks stiff. That is the hero's art (PixelLab, 13.5), not the capture, and it
is the truthful half of the grader's defect: he has attack, dash and guard frames worth showing,
and no jump frame worth showing. It goes to the queue as the next hero art item.

## Checks

`tests/test_capture_act.gd` (new): a guard is raised two frames after the press and still up
twenty frames on with no second press, and a hero with no shield raises none; a dash is under way
within five frames and carries him the way he leans; a jump has him in the air ten frames on; an
attack swings once and holding the button swings no second cut; without `press` a button is held
and not pressed; every row of `GUARDIAN_MOMENTS` has an answer (the Likeness's rise excepted, and
that held), a guard row wears a shield, and every action named is one the capture knows; and the
capture points `Settings` away from the PC's file before the game loads it, at a file that does
not exist.

Mutation check, in four parts, each failing its own check: `act` that does not hold the guard
(the guard is down); a lean left that leans right (carried 38 px the wrong way); Durgan's row
with its `--act` taken off; and the `Settings.path` line removed.

## Also

- Design bible 12.0: "The hero plays in them (pass 754)", with the three rules and what is still
  open. A grade set's fight frames now include at least one hit frame and at least one guardian's
  moment; `CLAUDE.md` says the same.
- All 29 pictures in `workbench/catalog/fights/` are redone.
- README's playtest link already points at `sagedragoon79/Yldenfall`.

## Rubric (design bible 15.3)

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged in play. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged in the game. The pictures the grade reads now show the hero's dash, guard and cut; they also show that his jump frame is his idle stance in the air. |
| Bosses | 10 | 99 | Unchanged in play; each guardian's picture is now of its tell and the answer to it. |
| Systems | 10 | 99 | The capture drives the hero through his own input and takes its options from the defaults, so a picture no longer depends on the PC it is taken on. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.8.

## Next

- **The hero's jump clip** (new, from this pass): the rise frame reads as idle. A rise with a knee
  up and the cloak trailing, and a fall with the legs apart, in PixelLab from his approved base.
  State the cost first.
- **The standing guardian item's fourth round starts with the Haar Wyrm** (`-- --practice=1`),
  with pass 753's ask: does the fight tax the player for something he cannot read.
- The pass 753 grade's second and third defects stay in the queue in its order: the foes read as
  assets from separate games; the tells barely exist (the core's beams thin uniform lines with no
  origin glow or impact flare, Snapcrown's vine with no tell in its own frame).
- Still open: the 100 ms room budget (pass 746); the 13th palette ramp, waiting on Sean (pass
  740); painting the Everbloom's heart on the core's pattern (pass 753).
