# Pass 853: Skyrend's stoop is wind, and claws in the stone

**Why this pass.** No note from Sean, here or on the remote workbench. The first item of the queue, the core's body, waits for his OK. The next is Skyrend's landing mark, which the grades of passes 849 to 852 all name.

## Audit

| What | Before |
| --- | --- |
| The mark | a line two pixels deep between two standing feathers: "a thin pale strip", "brackets" |
| What joins it to the bird | a string of small feathers |
| The talons | the same as in flight |
| The landing | a shake, and nothing on the ground |
| Where the mark is drawn | from the falling roc's own middle, so in captured frames at the end of the stoop it hung above the ground |

## Fix

- **Storm light gathers round the talons** through the tell.
- **Wind falls from them onto the mark** (`shaders/stoop_wind.gdshader`), as wide as the roc where it lands and never wider.
- **Six claws are scored down into the stone**, deepening through the tell. Planks are only scratched, and nothing is scored past an island's edge.
- **Dust beats up at the ends** in place of the standing feathers. A first version was a clean curl, and by eye it was one more ornate bracket.
- **The landing bursts** in dust and feathers, and the scars cool.
- **The mark lies in the world**, so it stays on the ground while the roc falls.

The mark's place and width, and the stoop's timing, reach and damage, are unchanged. Before and after: `shots/pass-853-skyrend-stoop.png`.

## Tests

- New: `test_the_stoops_wind_falls_on_its_mark_and_its_claws_score_the_ground`, on the open floor, an island's edge and a landing's planks.
- Mutation checks, made together in one run: a mark drawn from the roc, claws scored past the island's edge, no scars on landing, and a wind wider than the roc. 10 of the 24 checks failed, the number those four should break.

The result of the local suite is in the pull request.

## PixelLab

Nothing spent.

## Bible

New 12.278. 8.6 and 12.218 point to it. Skyrend's guardian brief says what the tell looks like now.

## Rubric

| Category | Weight | Score | Why |
| --- | --- | --- | --- |
| Movement feel | 20 | 99 | Unchanged. |
| Combat and enemies | 15 | 99 | Unchanged. |
| World and level design | 15 | 98 | Unchanged. |
| Art cohesion | 15 | 98 | One more tell is painted, not marked. The core's body still isn't. |
| Bosses | 10 | 99 | The stoop's tell starts at the talons and leaves its trace. |
| Systems | 10 | 99 | Unchanged. |
| Audio | 5 | 99 | Unchanged. |
| Stability and performance | 5 | 99 | Unchanged. |
| Story and world | 5 | 99 | Unchanged. |

## Next

- The core's body, once Sean picks a base. The Heart's body in phase 3 should match it.
- The Drowned Warden's wave: pull the water back visibly before it comes.
- The storm's bolt over the Roost (`StormStrike`) is still plain lines and circles.
- The zones' shelves are repeated strips: three or four silhouettes a zone with uneven ends, the Evercrown's first.
- Backdrops in coarser pixels than the sprites (Vorrhallow's kings, the Spires).
