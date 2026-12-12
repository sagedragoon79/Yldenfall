# Pass 715: the Likeness follows you up the steps, and its opening costs nothing to stand in

Date: 2026-12-11. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule break
in its arena, sharpen one attack's tell or pattern". This pass takes the Likeness, the ninth
guardian of the rush. No PixelLab generations or Autosprite credits were spent: the shadow is
drawn in code from the hero's sheet.

## Audit

A scripted hero with the Climbing Glove, the Rune Dagger, the Delver's Pick, the Featherstep
Boots, the Deluge, the Elven Stride, Emberfall, the Tempest Lance, Wisplight, the Seer's Lens,
the Stillstone and the Severance (what the critical path gives by the Crown Gate) played, with
the real controller in the real sealed hall, each thing the fight asks of him. With the dagger
in his off hand he has no shield, so nothing here is parried.

- **The trade at the mirror line held.** One cut where the two meet, then a step away begun
  anywhere from 0.07 to 0.43 s later: the cut lands and the echo strikes air. Three cuts in a
  row trade about evenly, as the fight means them to.
- **The cut from behind held.** A jump up to 0.3 s into the 0.45 s rise clears it, and so does
  a run. A jump later than that is cut. Each answer leaves one or two cuts on the spent shadow.
- **The Blade's two cuts and heavy held.** A step back as the first cut is told clears all
  three, and two cuts land in the 0.6 s after the heavy.
- **The bolt held.** A duck lets it over and a jump lets it under. Stood in, it lands.
- **The dash held.** A jump 0.15 to 0.35 s into its 0.45 s tell clears it, and so does a run
  away: the new jump's shorter hang did not close the window. A jump as the tell starts lands
  too early, and a jump after 0.4 s is too late. A stride answers it only on the frame it
  launches: a stride into the tell runs into the standing shadow.
- **The landings were a refuge.** Older than the new jump. Out of the glass the shadow walked
  on the hall's low floor and had no way up the two 32 px steps at either end. With the hero on
  a landing the Blade shadow walked into the step and stood there, for as long as he liked
  (ten seconds measured, nothing lost). The Arcana cast only within 64 px of his height and the
  Wanderer dashed only within 48: neither did anything at all. He has a dagger and two spells
  to throw down.
- **The spent shadow cost 10 to touch.** A hero who ran right in to it in the 0.6 s after its
  own blow, the one opening he has without a shield, lost a touch and landed no cut (as with
  the Foreman, Durgan, Gloamweaver, Snapcrown, Skyrend and Thane Vorrund).
- **The dash's tell was the idle stance.** The shadow stood as it stands at rest, with the
  glint every tell wears, and nothing said how far it would come.

## What changed

Design bible 8 (the openings table) and 8.8; `docs/art/guardian-briefs.json`; `Likeness`.

- **It follows you up the steps** (`LEVEL` 24 px, `JUMP` 330 px/s, `_after`). When the hero
  stands 24 px or more above or below it, the freed shadow comes after him as he went: it walks
  to him, jumps each step it walks into (a 45 px rise) and walks off a ledge after him. It
  chooses with its feet down and keeps the choice through its own jump or fall, so it does not
  start a cast at the top of a hop. In the air it wears the hero's rise and fall. The false
  double does the same. All three branches reach a hero on a landing and strike him there.
- **Spent or reeling, it costs nothing to touch** (`harmless_to_touch`, `TOUCH`). On its feet
  it costs 10. The false double has no opening, so only reeling makes it harmless.
- **The dash's tell draws its reach** (`DASH_REACH`, 152 px). The shadow draws back in the
  first frame of the hero's own dash, and a violet streak runs out from its chest as far as the
  dash will carry, with a bright mark at its end.

Pictures looked at: the dash's tell at 3x in the room's camera, 0.37 s in. The streak reads at
once against the dark hall, and its end mark stands just past the hero. The climb was not
caught in a picture (the capture scene does not start this fight with the hero on a landing);
the tests play it.

Seen in that picture, and not fixed here: the shadow is drawn from the old `player` sheet, a
short hooded figure, and the hero beside it is the PixelLab hero, a head taller, bare-headed, in
plate. It no longer reads as his reflection. That is the next thing this fight needs (see Next).

## Tests

New `tests/test_likeness_arena.gd` (eight tests).

- `test_the_blade_shadow_follows_him_up_the_steps`, and the same for `arcana` and `wanderer`:
  the hero stands on the west landing and does nothing; the shadow leaves the floor within 7 s,
  climbs both steps, and strikes him. Then he drops to the floor and it comes down after him.
- `test_the_spent_shadow_costs_nothing_to_touch`: after the Blade's heavy, run in to 30 and
  4 px and cut until it moves; stalking it costs a touch; the false double spent still does.
- `test_the_cut_from_behind_is_jumped_and_its_opening_is_free`: four jump timings, a run, and
  standing still, then cuts from right beside it as it stands spent.
- `test_a_cut_at_the_mirror_line_and_a_step_away_costs_nothing`: four timings of the step.
- `test_the_dash_is_jumped_and_its_streak_ends_where_it_does`: three jump timings, a run,
  standing in its line, the tell's pose, and where it stops against `DASH_REACH`.
- `test_the_bolt_is_ducked_or_jumped`.

Mutation checks: with the climb taken out, all three branches fail (9 checks); with the touch
always charged, the spent shadow costs 20 through no armor and no cut lands (3 fail); with the
streak drawn half as long, the dash stops 82 px past it (1 fails).

Full suite on this PC: see the pull request for the count. Wall-clock budgets (a room's load, a
settled frame) have failed here on unchanged main when another program is busy (pass 714);
CI's run is the one that counts for them.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | The Crown Gate is walked on the new jump. Four arenas are not yet. |
| Art cohesion | 15 | 98 | Unchanged. The shadow no longer matches the hero it copies. |
| Bosses | 10 | 98 | The Likeness reaches a hero anywhere in its hall, its opening costs nothing to stay in, and its dash says how far it comes. Four guardians are not checked yet. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.6.

## Next

The independent grade follows this pass's merge (every fifth pass). Pass 716 takes the Drowned
Warden in boss practice (`-- --practice=10`), then the Everbloom's three forms, one a pass,
asking the same of each. For the Likeness, later: draw the shadow from the hero's own PixelLab
sheets (the body set he wears), so it is his silhouette again; that needs the blade and hand
points the old sheet carries, for every clip it mirrors. The Arcana shadow, up on a landing with
the hero, backs off the ledge to keep its distance and climbs again. A stride into the dash's
tell runs into the standing shadow, and nothing in the tell says a stride must wait for the
launch. The capture scene cannot start this fight with the hero on a landing. For Thane
Vorrund: a fallen pose, a mark for when to turn the glass. For Skyrend: a streak along the
stoop. For Snapcrown: a thicker vine. For Gloamweaver: the high ledge, the faint floor shadow, a
cut of her own for the ride. For Durgan: a phase 1 that asks a hero off a ledge. A body in the
west wall still shows through the Root Chamber's west door.
