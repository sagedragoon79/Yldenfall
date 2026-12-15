# Pass 733: the Likeness keeps to its ledge, and its heavy is marked on the ground

Date: 2026-12-14. No new notes from Sean. Top of the queue (Sean, 2026-12-10): one guardian a
pass, "play it in boss practice on the new movement, fix what the new jump and one-wall rule
break in its arena, sharpen one attack's tell or pattern". The second round goes on in the
rush's order to the Likeness (`-- --practice=9`), whose first round (pass 715) left open that
the Arcana shadow backs off a landing's edge and climbs again. No PixelLab generations or
Autosprite credits were spent: the shadow is the hero's own sheet cut out of the dark, and the
hero's art is Sean's own.

## Audit

A scripted hero with the gate's kit played the sealed Crown Gate in all three branches, on the
hall's floor and on the west landing, two 32 px steps up.

- **The Arcana shadow fights the landing, not the hero.** With both on the west landing it
  casts once, then backs away to hold its 150 px (`KEEP`) — and the landing ends 40 px behind
  it. It steps into the air, falls the two steps to the hall floor, is no longer level with
  him (`LEVEL`), climbs both steps again, casts, and backs off again: in a seven-second watch
  it left the landing and was back on the hall floor. Pass 715 taught it to come up the steps; it
  had nothing telling it not to walk back down off them. The Blade and Wanderer shadows never
  retreat, so neither shows this.
- **Nothing on the ground said how far the heavy reaches.** Its 0.5 s tell is a glint at the
  hand and the blade's own raised pose, as the two cuts before it are. The lunge carries it
  28 px and the blade's rect reaches 41 px past that, so the step back that answers it is a
  step of 69 px, learnt only by being hit from there. Every guardian from pass 726 on marks
  what its blow reaches from the tell's first frame; this one did not.
- Everything pass 715 fixed still holds: the trade at the mirror line, the cut from behind,
  the bolt ducked or jumped, the dash's streak, and the spent shadow costing nothing to touch.
  No surface in the hall is now out of reach of any branch in any phase.

## What changed

Design bible 8.8; `docs/art/guardian-briefs.json` (phase 2, the Blade's tell and counter, the
Arcana's tell); `Likeness`; `workbench/capture/capture_all.py`.

- **It keeps its distance, not off a ledge** (`ground_ahead`). Before backing away the shadow
  probes half a body and a whole body behind its feet for ground; with none there it stands
  where it is and casts from the edge instead. Walking the other way, toward the hero, is
  deliberately unchecked: that is how it follows him down off a landing, which pass 715 built
  and its test still holds.
- **The heavy's reach is a bar on the ground** (`heavy_mark`, `_measure_heavy`, `_draw_marks`).
  From the tell's first frame a bar of the shadow's own crystal light lies on the ground it
  stands on (`ground_under`), from the blade's near edge out to `HEAVY_REACH`, 69 px: the
  lunge's `HEAVY_CARRY` of 28 px and the blade's rect past it. A post stands at each end, and
  while it gathers a line of beads runs from the blade down to the far post, each bead on a
  dark bed so the hall's polished floor does not swallow it. The bar is measured where it
  gathers and held still through the lunge, so the blow runs along the bar instead of pushing
  it ahead, and it is gone the frame the blow is spent. Thane Vorrund's landing (pass 732) and
  Gloamweaver's (pass 729) are drawn the same way.
- `HEAVY_DECEL` is now a named constant (900 px/s/s, what the lunge was already decaying by),
  so the reach the bar draws is derived from the lunge rather than guessed beside it.
- Looked at in a fight frame at 1x and 2x: the bar on the hall floor under the gathering
  shadow, the posts clear of the floor's own reflection, the beads running back up to the
  raised blade. The workbench has a new fight frame, `fights/likeness-heavy-tell.png`: 0.3 s
  into the tell, with the mirror already broken.

## Tests

Two new tests in `tests/test_likeness_arena.gd`.

- `test_the_arcana_shadow_does_not_back_off_the_landing`: both on the west landing, the hero
  doing nothing for seven seconds. The shadow never leaves the landing, casts at him at least
  twice from where it stands, and he is struck for standing there.
- `test_the_heavy_is_marked_as_far_as_it_reaches`: nothing is marked while it stalks; on the
  tell's first frame the bar is on the ground it stands on and runs out to `HEAVY_REACH`; it
  holds still through the lunge; the blade really does bite that far by the lunge's end
  (measured from `blade_rect` every frame, within 3 px); and the bar is gone once the blow is
  spent. The 0.5 s tell is checked against `Enemy.MIN_TELEGRAPH`.

Pass 715's nine tests still hold unchanged.

Mutation checks: with the ledge probe removed the Arcana test fails on the landing check (the
shadow is 64 px below it mid-window). With `HEAVY_REACH` moved 20 px the heavy test fails on
the measured bite; with `heavy_mark` returning nothing it fails on the tell's first frame.

## Rubric (design bible 15.3)

| Category | Weight | Score | Notes |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 99 | Unchanged. |
| Art cohesion | 15 | 98 | Unchanged. |
| Bosses | 10 | 99 | The Arcana shadow no longer fights the landing it stands on, and the heavy's 69 px is read off the ground before it comes. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

Weighted: 98.9.

## Next

The second round goes on in the rush's order: the Drowned Warden (`-- --practice=10`), whose
first round left open that a jump out of the water clears the wave at one timing in six, that
a hero on the plank is answered only by the thrust and the geyser, and that there is no fight
frame of it on the workbench. Ask of every attack: is it aimed at the hero; of every landing,
is it marked where he stands from the first frame; and of every arena, is there a surface a
hero can stand on where nothing in a phase reaches him. The Likeness's own shadow is still
drawn from the base hero sheet, so it no longer matches the armour the hero wears over it:
that is an art item for the next art pass. The marsh road's rain and fog overlay is still the
grade's first art defect, and old Hearthroot the first of pass 725's.
