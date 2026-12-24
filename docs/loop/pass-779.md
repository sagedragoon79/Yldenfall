# Pass 779 (art pass 13): the Drowned Warden, animated and in its fight

**Why this pass.** The first item of the queue is Sean's (2026-12-21): the Drowned Warden's base is
approved, polish it, then animate it. Pass 778 was the polish. This pass makes the clips and puts
them in the fight, in the manner of Thane Vorrund (pull request 870).

## Audit

The Warden was the last thing in the Wellspring drawn in flat blocks of code, at pixels several
times the hero's. Its thrust follows the hero at any angle, so the blow can't be a frame of a
sheet, and its trident, 121 px long, does not fit a 256 px canvas once it is swung.

## Fix

- **Eleven clips from the approved base**, on one sheet of 16 animations (`drowned_warden`).
- **The trident is a part of its own.** `tools/art/warden_cut.py` cuts it out of the base pixel for
  pixel. Every clip that swings it has an empty far fist. `tools/art/warden_clips.py` marks the
  fist and the angle on each frame, and the game turns the trident there, behind the body. The
  tines end where the blow does, aimed level, up or down.
- **Each tell has a pose of its own**: drawn back (thrust), both arms up (wave), chest open and arms
  wide (undertow), the trident turned over (slam). The blow is held through the opening after it.
- **It is seen to sink** as it dives. It used to turn into a dark blob on the dive's first frame.
- **Its death is seen**: to its knees, eyes out, lamp out, and down into the spring. The killing
  blow's flash stayed on it for the whole two seconds, because the dead no longer tick. It goes out now.
- **Sean's cleaned turn frames are found.** The importer looked in `art/cleanup` only under a clip's
  full source path, so frames in `art/cleanup/<boss>/turn/` would have been passed over.

The fist the thrust is measured from, every hitbox and every number of the fight are where they were.

Looked at in the Wellspring, every state in motion, at 1x and 2x (`shots/drowned-warden-in-the-fight.gif`).

Seen and left:
- The room's light takes much of the warmth out of the bronze, as it does for every foe.
- The plank over the pool hides its face when it stands under it, as it did the old drawing's.

## Cost

12 `animate_image_pixminimax` calls: 16 generations of the subscription, no credits. One retake: the
thrust's strike turned its back to us, so the strike was made again from the drawn-back frame.

## Test

- `test_the_warden_is_drawn_from_his_sheet`: a clip for every state, the trident once and only once,
  the tines at the thrust's end at five angles both ways, the slam's tines inside its box, its height.
- `test_the_beaten_warden_is_seen_to_fall`: every frame of the death is drawn, and the flash goes out.
- `test_drowned_warden_is_carved_in_planes_with_a_rim` went with the code drawing it described.
- Mutation checks: with the trident not sliding through the fist, 10 checks of the first fail; with the
  death's redraw and the flash's fade taken out, 201 of the second.

## Bible

8.10 says how it is drawn. The enemy style guide has step 1f: cut a long weapon off the base, and
turn it in code. The guardian brief's look is rewritten.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | The Warden is at the hero's pixel size. Snapcrown, Skyrend, the avatar and the mini-bosses are not yet. |
| Bosses | 10 | 99 | Its tells read by pose. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 98 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- Sean's 13th palette ramp, and the far and ridge layers posterized onto it.
- The guardians' frozen deaths (bark_captain, clockwork_alpha, durgan, foreman, hag_matriarch, likeness).
- The catalogue's wrong pictures.
- The Marsh Hag Matriarch's base, for Sean's approval.
