# Yldenfall: notes for agents

Sean (the owner) wants to be hands-off. Make design decisions yourself, consistent with
`docs/design-bible.md`, which is the source of truth. If you deviate from it, update the
bible in the same pull request and say why. Keep the Claude Doc version in sync when the
bible changes substantially (link in the project memory).

## Names

Yldenfall is an original game (design bible 1 and 2). It began as a remake of another game, and every
name from that game was retired in pass 461: `data/rename_map.json` lists each with its new name, and
`test_no_retired_name_is_left` fails if one comes back. Pass 462 renamed the internal ids and files the
same way (`ids` in that file; `GameState.migrate_ids` brings older saves over). Give anything new a name of its own.

## Engine and commands

- Godot **4.7.2** (pinned in `tools/godot-version.txt`). GDScript with static typing.
- Run tests: `GODOT=<godot binary> tools/run_tests.sh` (must pass before merging). The same suite in parts, 12 at a time:
  `GODOT=<godot binary> python3 tools/run_tests_split.py` (the whole suite; CI runs it this way too).
- Screenshot a room: `GODOT=<godot binary> tools/screenshot.sh out.png [tileX,tileY] [room]`.
  Uses `xvfb-run` where present (Linux, CI); elsewhere (Windows) it opens the window off-screen.
  Look at screenshots of anything visual you change.
- Regenerate sound effects: `python3 tools/audio/sfxgen.py`. Placeholder music and ambience:
  `python3 tools/audio/musicgen.py` (needs ffmpeg). A file Sean supplies with the same name in
  `assets/music/` (.ogg, .mp3 or .wav) replaces a placeholder. Check the mix for clipping and stray levels:
  `python3 tools/audio/levels.py --check`. Palette: `python3 tools/art/palette.py`.
- Regenerate zone tilesets and parallax backgrounds: `python3 tools/art/tilegen.py` (every new
  zone folder in `levels/` needs a material spec there; a test checks it). Its tests: `python3 tools/art/test_tilegen.py --jobs=10`.
- The laid-stone zones' walls, one large drawing each (bible 12.227): `python3 tools/art/wallgen.py` (`--sheet OUT.png` to look at them).
- The High Boughs' wood, one large drawing, and the map of its plates that the deep shade reads (bible 12.243): `python3 tools/art/barkgen.py` (`--sheet OUT.png`).
- The Evercrown's flesh, one large drawing of petals, and its map for the deep shade (bible 12.250): `python3 tools/art/fleshgen.py` (`--sheet OUT.png`).
- The Everbloom's core, the eye (bible 12.301), from its PixelLab pictures: `python3 tools/art/core_eye.py` (`--sheet OUT.png` to look at it). `core_paint.py` asks for its lids; `core_review.py` made the base's review picture.
- The Everbloom's heart, the same eye torn loose, and the Tree's roots that hold it (bible 12.302): `python3 tools/art/heart_eye.py` (`--sheet OUT.png`), after `core_eye.py`. `heart_paint.py` asks for the bark; `heart_review.py` made the picture of the base with a face.
- The Veins' stalk with its six wounds, from its four PixelLab pictures (bible 12.276): `python3 tools/art/bloom_stalk.py` (`--sheet OUT.png`). The Evercrown's ridge and near layer, the inside of the flower:
  `bloom_inside.py --sheet OUT.png` to look at them; `tilegen.py` packs them.
- The Heartwood's wood, one large drawing of roots, and its map for the deep shade (bible 12.259): `python3 tools/art/heartgen.py` (`--sheet OUT.png`).
- The Drowned Warden's wave, its warning in gold strokes, along the ground and as six still drawings of it (bible 12.230, 12.231, 12.285 to 12.288, 12.300 and 12.306): `python3 tools/art/wavegen.py` (`--sheet OUT.png` to look at it). His plate's value steps are
  `tools/art/warden_steps.py`, which `pixellab_sheets.py --only=drowned_warden` runs; then `castgen.py --only=drowned_warden`.
- Thane Vorrund in gold where his leap lands (bible 12.290 and 12.297), a few strokes laid over a frame of his leap: `python3 tools/art/leap_ghost.py` (`--sheet OUT.png`). If `castgen.py` changes that pose, lay the strokes again. His clips:
  `thane_clips.py`, then `pixellab_sheets.py` and `castgen.py`, both with `--only=thane_vorrund,thane_vorrund_cracked`. His value steps, in both
  phases (bible 12.293), are `thane_steps.py` (`OUT.png` to look at them), which `pixellab_sheets.py` runs.
- The Crystal Dwarf's rust and bronze (bible 12.298): `dwarf_rust.py` (`OUT.png` to look at them), which `pixellab_sheets.py` runs; then `castgen.py` and
  `glassgen.py`, all with `--only=crystal_dwarf`.
- The Marsh Hag Matriarch's clips (bible 8): `python3 tools/art/hag_clips.py` (`--sheet OUT.png` to look at them), then `pixellab_sheets.py` and
  `castgen.py`, both with `--only=hag_matriarch`.
- The Bark Knight Captain (bible 8): `python3 tools/art/bark_captain_cut.py`, then `bark_captain_clips.py` (`--sheet OUT.png` to look at them), then
  `pixellab_sheets.py` and `castgen.py`, both with `--only=bark_captain`, then `bark_captain_plates.py` (`--sheet OUT.png`), which bares his heartwood.
- The Clockwork Alpha (bible 8): `python3 tools/art/alpha_cut.py` takes the key off the base, then `alpha_clips.py` (`--sheet OUT.png` to look at them), then
  `pixellab_sheets.py` and `castgen.py`, both with `--only=clockwork_alpha`.
- The Ylden's taproot in the Taproot Vault (bible 12.235): `python3 tools/art/taproot_paint.py` (`--sheet OUT.png` to look at it).
- The Threshold's great bud (bible 12.244), from its PixelLab picture: `python3 tools/art/great_bud.py` (`--sheet OUT.png` to look at it, lit and dark).
- The Root Shrine's standing stone in its cradle of roots (bible 12.245), from its PixelLab picture: `python3 tools/art/root_cradle.py` (`--sheet OUT.png` to look at it, lit and dark).
- The Marsh Road's punt in its bog oak (bible 12.246), from its PixelLab picture: `python3 tools/art/scribes_punt.py` (`--sheet OUT.png` to look at it, lit and dark).
- The Heart Stair's lesser heart (bible 12.247), from its two PixelLab pictures: `python3 tools/art/lesser_heart.py` (`--sheet OUT.png` to look at it, lit and dark).
- The Drowned Market's great scale (bible 12.248), from its PixelLab picture: `python3 tools/art/great_scale.py` (`--sheet OUT.png` to look at it, lit and dark).
- The Drift Well's hung shard and its loose stones (bible 12.249), from its PixelLab picture: `python3 tools/art/hung_shard.py` (`--sheet OUT.png` to look at it).
- The Sky Steps' great belfry and its two broken towers (bible 12.251), from their PixelLab pictures: `python3 tools/art/great_belfry.py` and
  `broken_towers.py` (`--sheet OUT.png`). Paint a large landmark over a flat blockout on a green key, background kept, or it comes out a third too small.
- The Hall of Still Water's great window with its stopped flood, and Thane Vorrund's throne (bible 12.252), from their PixelLab pictures: `python3 tools/art/still_flood.py`
  (`--sheet OUT.png` to look at them, dry, lit and together).
- What the platforms stand on, four painted supports a zone (bible 12.253), from their PixelLab sheets: `python3 tools/art/support_paint.py` (`--sheet OUT.png` to look at them).
- The Evercrown's shelves, four shapes cut to every length, and the stem their arms are bent from (bible 12.281): `python3 tools/art/bloom_shelves.py` (`--sheet OUT.png`), then `support_paint.py` for the stems they stand on.
- The buds that hold the springs' light over the Everbloom's heart (bible 12.282), from their PixelLab picture: `python3 tools/art/bloom_sockets.py` (`--sheet OUT.png` to look at them, shut and open).
- The vault over the Heart, its two stems and the light the flowers throw on them (bible 12.308), from their PixelLab pictures: `python3 tools/art/heart_vault.py` (`--sheet OUT.png` to look at them).
- The ladders, one style to a zone (bible 12.257), from their PixelLab pictures: `python3 tools/art/ladders.py` (`--sheet OUT.png` to look at them).
- The Windward Climb's great mill (bible 12.262), from its PixelLab picture: `python3 tools/art/great_mill.py` (`--sheet OUT.png`). The Fountain Plaza's back wall (bible 12.263), the same way: `three_mouths.py`; the Smelter's crucible and furnaces (bible 12.264): `smelter_hall.py`. The Sunken Spring's drowned halls and piers (bible 12.266) and the Storm Spires' lightning-works and islands (bible 12.267) are packed by `tilegen.py`; so is the Haar's drowned wood (bible 12.272), which `marsh_wood.py` puts together from cut-outs (`--sheet OUT.png`). The Fallen Bridge's Bridge Bearer (bible 12.268): `bridge_bearer.py`. A new landmark or backdrop:
  add its blockout to `tools/art/scene_paint.py`, which asks PixelLab for it at its final size.
- Vorrhallow's hall of the dwarf kings and its near pillars (bible 12.296), seven pictures, each plane on its own tones: `python3 tools/art/kings_hall.py --sheet OUT.png` to look at them; `tilegen.py` packs them.
- The stillglass grown through each Evercrown foe (bible 12.236): `python3 tools/art/glassgen.py` (`--sheet OUT.png` to look at it). Rerun it
  after `castgen.py` changes one of those foes' sheets.
- The swing's smear, forward and back (bible 12.239 and 12.271): `python3 tools/art/slashgen.py` (`--sheet OUT.png` to look at it). The hit spark's sheet: `python3 tools/art/sparkfix.py`.
- What the deep mass holds, buried roots, glass seams and broken beds (bible 12.229): `python3 tools/art/deepgen.py` (`--sheet OUT.png` to look at them).
- Player sprite sheet: `python3 tools/art/spritegen.py`. Enemy sheets: `python3 tools/art/castgen.py`.
  Townspeople, from their `look` in `data/npcs.json` (rerun after adding a person; `--sheet OUT.png` to look at them):
  `python3 tools/art/townsfolk.py`. Everyone is now painted in PixelLab (`art/pixellab/people/<id>/`, bible 12.255), which it leaves alone: `python3 tools/art/people_paint.py`.
  A town's own backdrop and the scatter between its houses, from `art/pixellab/towns/<town>/`: `python3 tools/art/town_backdrop.py` and `python3 tools/art/scatter.py`. The towns' painted houses, from `art/pixellab/houses/` (bible 12.213):
  `python3 tools/art/house_fronts.py` (`--sheet OUT.png` to check the doors and panes). A new house is painted over a blockout with `house_paint.py`, which says how. The Fountain Plaza's two great doors (bible 12.275): `python3 tools/art/hearth_doors.py` (`--sheet OUT.png`). The key doors and the water-clock (bible 12.214):
  `python3 tools/art/doors_and_clock.py`. Room decor atlases:
  `python3 tools/art/decorgen.py`. Screenshot one player frame with `--shot-pose=slash1:1` (`slash1:1:armed` puts the sword in his fist).
- Boss practice (a development tool, design bible 11): launch with `-- --practice` for the title's Boss practice row, or
  `--practice=N` to start guardian N (the rush's order) at its door with its par kit. Reports go to `user://practice_log.csv`.
  Rerun `tools/levels/practice_kits.tscn` (headless) after moving a Life Fruit, Mana Dew or Potion Shard, and update `BossPractice.KITS`.
- The Haar Wyrm's rig (design bible 8.4 and 13.7): `python3 tools/art/wyrm_rig_pack.py` packs Sean's head, body and
  neck art into `assets/bosses/haar_wyrm/` (`--sheet OUT.png` to check the clips line up). Film it with the game's
  `--wyrm-seed=N --wyrm-reel`; `--wyrm-drawn` shows the old code-drawn one beside it.
- Snapcrown's painted parts (design bible 12.210): `python3 tools/art/snapcrown_parts.py` (`--sheet OUT.png` to look at them).
  Skyrend's (bible 12.216), the same way: `python3 tools/art/skyrend_parts.py`.
  A guardian painted in parts ends its painter with `relined` and gets a row in `FoeLight.GUARDIANS` (bible 12.217).
- UI pixel font (every glyph is drawn in the script; `PixelFont` loads it): `python3 tools/art/fontgen.py`.
  Draw UI text with `PixelFont.draw`, never `draw_string` with another font.
- The shop's painted keepers, wares and counters, and the carved frame every menu wears (bible 12.265): `python3 tools/art/shop_pictures.py` (`--sheet OUT.png`), from what
  `shop_paint.py` asks PixelLab for. The Heartwood's hardened sap: `python3 tools/art/ambergen.py`. A new shopkeeper needs a bust, and a new ware a painting, from `shop_paint.py`.
- The hero's three shields (bible 12.273), painted over the shop's wares: `python3 tools/art/shield_paint.py` (`--sheet OUT.png` to look at them).
- Item icons (`UiArt` loads them; rerun after adding an item, or repainting a ware): `python3 tools/art/icongen.py`
  (`--sheet OUT.png` writes a 4x contact sheet to look at).

## Conventions

- Most nodes are built in code (`class_name` scripts), not hand-edited `.tscn` files.
- Rooms are text files in `levels/` loaded by `scripts/world/room.gd`. Legend, doors and map
  placement in `levels/README.md`. `World` moves the player between rooms.
- Anything that must survive a room change or a save lives in `GameState.data`, not on nodes.
- New rooms must pass `tests/test_reachability.gd` (critical path, pickups, no soft-locks).
  Layout rules of thumb are at the end of `levels/README.md`.
  The gym is generated: edit `tools/levels/gen_gym.py`, then run it.
- Enemies extend `Enemy` and must telegraph attacks for at least `Enemy.MIN_TELEGRAPH`.
- Combat numbers live in `scripts/player/combat_tuning.gd` (design bible 5.3).
- Movement numbers live in `scripts/player/movement_tuning.gd` and must match design bible
  section 6. Change both together and keep `tests/` asserting them.
- The player reads intent from `PlayerInput`, never from `Input` directly, so tests can script it.
- Player options live in `Settings` (`scripts/data/settings.gd`, saved to user://settings.cfg). The game
  loads them at start; tests never do. The test runner points `Settings.path` at a test file and resets every option before each test, and it fails a test that leaves an option (or other global state) changed, so put back what you change.
- Collision layers: see `docs/architecture.md`.
- Every new mechanic gets a test in `tests/`.
- PixelLab (second art generator): `python3 tools/art/pixellab.py` (balance, post, job, get). The token is a cloud network secret for api.pixellab.ai (the proxy adds the header;
  off the cloud set `PIXELLAB_API_KEY`); never commit it. It also feeds the PixelLab MCP server in `.mcp.json`. Every call is logged in
  `art/pixellab-ledger.csv`; outputs land in `art/pixellab/`. The hero and his gear are made in PixelLab (Sean, 2026-10-30; design bible 13.5): `python3 tools/art/pixellab_sheets.py` packs the clips for the importer.
- Enemy and boss art follows `docs/art/enemy-style-guide.md` (the art loop, 2026-11-05). Review foes with
  `xvfb-run -a <godot> --path . res://tools/art/lineup.tscn -- --out=OUT.png --only=<foe>` (every state, at 2x).
- Autosprite credits are limited: log every call in `art/autosprite-ledger.csv` and spend them
  only on character animation (design bible section 13.2).

## The iteration loop

Each pass: build, run tests and screenshots, review against the bible, score the rubric
(design bible 15.3), and record it in `docs/loop/pass-NN.md`. Fix the lowest categories next.

## The workbench

`workbench/` is Sean's live window into the build (it runs on his PC; the loop moved there from
the claude.ai project on 2026-11-05). Start it with `python3 workbench/server.py` and open
http://localhost:8977.

- At the top of every pass, read `workbench/notes.json`. Set each `new` note to `seen` and put it
  at the top of `queue` in `workbench/tasks.json`. Sean's notes outrank the rubric's next category.
  When one is finished, set it to `done` with a short `reply`.
- Keep `workbench/tasks.json` current at every step (`doing`, `queue`, `done` newest first, `stuck`).
- When visuals change, refresh the pictures and catalogue (`GODOT` set as for the tests):
  `python3 workbench/capture/capture_all.py --redo --only=rooms` (or `things`, `people`, `gear`,
  `dyes`, `arenas`, `shops`, `fights`: real hits and tells, for the grade), then `python3 workbench/capture/build_catalog.py`. Clips:
  `python3 workbench/capture/make_clips.py`. Look at what they captured before trusting it.
- The workbench's Art direction group (zone art prompts, guardian briefs) reads `docs/art/zone-prompts.json` and
  `docs/art/guardian-briefs.json`. They are written by hand from the bible and the boss scripts: update them when a
  zone's look or a guardian's fight changes.
- Sean's remote copy is a private claude.ai artifact (his ask, 2026-12-22). Sync it at the start and the end of every
  pass, never on a timer: the steps are in `workbench/REMOTE.md`, the script is `workbench/remote.py`. Never share it.
- The old hosted copy on Vercel (with `push.py` and `deploy.py`) was retired on 2026-11-18: its sync posted the whole
  live state every minute and spent most of the account's transfer allowance. Don't bring it back without asking Sean.
- Commit any edit to a workbench file other than its data (`tasks.json`, `notes.json`, `grades.json`, `numbers.json`)
  on a branch, never leave it loose on main: a scheduled pass stands down until main is clean.
- After a meaningful pass, get an independent grade: 8 to 12 screenshots across the game to a
  separate agent with no hints (two to four of them fight frames, at least one a hit and one a guardian's moment, bible 12.0), scored out of 10 against Hollow Knight; add it to `workbench/grades.json`.
