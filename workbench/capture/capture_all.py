#!/usr/bin/env python3
"""Captures every picture the workbench catalogue uses, from the running game.

Usage: python3 workbench/capture/capture_all.py [--only=rooms,people,...] [--redo] [--jobs=3]
  Needs GODOT set to a Godot 4.7.2 binary (the console build on Windows).
  Pictures land in workbench/catalog/<section>/<id>.(png|jpg). Existing pictures
  are kept unless --redo, so a rerun only fills what is missing.

Kinds: things (foes, guardians and pickups drawn alone), rooms, people (each
townsperson in their room), gear (the hero wearing each piece), dyes, arenas
(guardians made of several parts, shot in their rooms), shops (the shop menu) and
fights (the game being played: a real swing landing on a foe, and a foe's tell).
"""
import concurrent.futures as cf, glob, json, os, re, shutil, subprocess, sys, tempfile, time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
CAT = os.path.join(ROOT, 'workbench', 'catalog')
GODOT = os.environ.get('GODOT', 'godot')
ARGS = dict(a[2:].split('=', 1) if '=' in a else (a[2:], '') for a in sys.argv[1:] if a.startswith('--'))
ONLY = set(filter(None, ARGS.get('only', '').split(',')))
REDO = 'redo' in ARGS
JOBS = int(ARGS.get('jobs', '3'))
fwd = lambda p: p.replace('\\', '/')


# Where a room taller than the view is photographed from, so its landmark is whole in the frame.
VIEWS = {'evercrown/drift_well': (22, 20), 'spires/sky_steps': (24, 16)}


def rooms():
    """Room id -> header dict (name, zone, npcs, boss, map)."""
    out = {}
    for path in sorted(glob.glob(os.path.join(ROOT, 'levels', '*', '*.room'))):
        rid = fwd(os.path.relpath(path, os.path.join(ROOT, 'levels')))[:-5]
        head, _, grid = open(path, encoding='utf-8').read().partition('\n---\n')
        h = {'npcs': [], 'boss': '', 'grid': grid.rstrip('\n').split('\n')}
        for line in head.splitlines():
            k, _, v = line.partition(':')
            v = v.strip()
            if k == 'npc':
                parts = [p.strip() for p in v.split(',')]
                h['npcs'].append({'x': int(parts[0]), 'y': int(parts[1]), 'id': parts[2], 'cond': parts[3] if len(parts) > 3 else ''})
            elif k in ('name', 'zone', 'boss', 'map'):
                h[k] = v
        out[rid] = h
    return out


def godot(scene, extra, timeout=120):
    # The window opens far off-screen, so captures never pop up over the desktop
    # (an off-screen window still renders).
    cmd = [GODOT, '--path', ROOT, '--position', '-8000,-8000', '--fixed-fps', '60', scene, '--'] + extra
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return 'timeout', ''
    return r.returncode, (r.stderr or '')[-400:]


def shot(out, game_args, **kw):
    """Runs workbench/capture/shot.tscn into a temporary PNG, then saves it to `out`."""
    tmp = os.path.join(tempfile.gettempdir(), 'wb_%d_%s.png' % (os.getpid(), re.sub(r'\W', '_', out)[-60:]))
    extra = ['--out=' + fwd(tmp), '--invulnerable'] + ['--%s=%s' % (k, v) if v != '' else '--' + k for k, v in kw.items()] + game_args
    code, err = godot('res://workbench/capture/shot.tscn', extra)
    if code != 0 or not os.path.exists(tmp):
        return 'FAIL %s (%s)' % (os.path.relpath(out, CAT), err.strip().splitlines()[-1] if err.strip() else code)
    save(tmp, out)
    os.remove(tmp)
    return 'ok   ' + os.path.relpath(out, CAT)


def save(src, out):
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if out.endswith('.jpg'):
        from PIL import Image
        im = Image.open(src).convert('RGB')
        im.thumbnail((960, 960), Image.LANCZOS)
        im.save(out, quality=86)
    else:
        shutil.copyfile(src, out)


def floor_mid(grid):
    """A standing tile near the middle of a room: an empty cell with ground under it."""
    w = max(len(r) for r in grid)
    for dx in range(0, w // 2):
        for x in (w // 2 + dx, w // 2 - dx):
            for y in range(len(grid) - 2, 0, -1):
                row, below = grid[y].ljust(w), grid[y + 1].ljust(w)
                if row[x] == '.' and below[x] in '#-' and grid[y - 1].ljust(w)[x] == '.':
                    return x, y
    return w // 2, len(grid) // 2


# Fight frames: (picture id, room, foe's legend character, moment). The hero is put
# beside the first such foe that has floor to stand on; see fight_spot.
FIGHTS = [
    ('heartwood-hit', 'heartwood/entrance', 'M', 'hit'),
    ('heartwood-tell', 'heartwood/dwarf_hall', 'D', 'tell'),
    ('boughs-hit', 'boughs/thicket_road', '!', 'hit'),
    ('haar-hit', 'haar/marsh_road', 'V', 'hit'),
    ('haar-tell', 'haar/marsh_road', 'p', 'tell'),
    ('spires-hit', 'spires/fallen_bridge', 't', 'hit'),
    ('vorrhallow-hit', 'vorrhallow/kings_kennels', 'j', 'hit'),
    ('vorrhallow-tell', 'vorrhallow/flooded_hall', 'q', 'tell'),
    ('tower-hit', 'tower/smelter', 'I', 'hit'),
    ('evercrown-hit', 'evercrown/threshold', 'D', 'hit'),
]
# Guardians' wind-ups: (picture id, arena).
GUARDIAN_TELLS = [
    ('roost-tell', 'spires/roost'),
]
# Guardians whose wind-up is not a state of the guardian's own: (picture id, arena, the
# capture scene's --when, the tile the hero stands on, the crop's box around him, and then any
# frames to wait after the moment and any game options). The Haar Wyrm's geyser, locked on a hero
# on the west floor (pass 725). Gnarlmaw's plunge, three quarters through its tell, with the fight
# started in phase 2 (pass 726). The Foreman's rockfall, half a second into its tell, with a rock
# over the hero beside the slumped golem (pass 727). Durgan's stomp, 0.4 s into its tell, with
# the hero on the west ledge, which the stomp shakes (pass 728). Gloamweaver's drop, a third of a
# second into her shiver over a hero on the high ledge who has cut her web once (pass 729).
# Snapcrown's vine, half a second into its tell, its runner's bud standing just past a hero
# 280 px off the root (pass 730). Skyrend's dive, a third of a second into its tell, its mark
# under a hero on the west island's top (pass 731). Thane Vorrund's leap, 0.4 s into its
# tell, its mark under a hero on the dais's top, where nothing reached him before (pass 732).
# The Likeness's heavy, 0.3 s into its tell, with the mirror already broken so its Blade
# branch is out of the glass and the bar of its reach lies on the hall floor (pass 733).
# The Drowned Warden's wave, 0.4 s into its tell, with the hero on the west island, level
# with the water, so the run marked on the water comes at him and climbs the step and the
# entry ledge behind him (pass 734; the Warden had no fight frame until then). The
# Everbloom avatar's lunge, 0.3 s into its tell, with the hero on the throne hall's floor
# west of it, so the bar of the drive's reach lies on the floor between them and its post
# stands past him (pass 735; the avatar had no fight frame until then). The Everbloom core's
# beam, two thirds through its tell, with the hero on the top ledge beside the core, where the
# line lies almost flat along the ledge, so the long stretch of ledge it burns is marked under
# him (pass 736; the veins had no fight frame until then). The Everbloom heart's burst, with
# the fight started in its last phase, where a root dragging it down is the only opening and
# the burst that ends the hold is marked on the floor the hero cut it from (pass 737; the
# heart had no fight frame until then). Snapcrown's vine again, with the hero on the east low
# perch, where the runner climbs the plank's face and runs its top to a bud at its far end
# (pass 747). Durgan's stomp waits 36 frames of its 42 frame tell now, not 24, so the bars
# and the wall crack are at their strongest in the picture (pass 744's note). Skyrend's
# volley thrown in under an island, with the hero on the floor in the west pocket, where the
# stoop cannot reach him and the roc drops to the mouth to throw flat along it (pass 748).
# Thane Vorrund's burst, 16 frames into its tell, with the fight started in his last phase and
# the hero on the hall floor in front of him, so the line of floor his spikes will take lies
# between them with a post at each end (pass 749; his burst had no fight frame before).
# The Likeness's cut from behind, 18 frames into its 27 frame rise, with the hero held still
# at the inner end of the west landing, where the shadow used to come up in the air over the
# step two rows below him and now comes up on the landing he is standing on (pass 750; the
# corner itself cannot be used, since the fight does not start within 64 px of the door).
# The hero answers each of them (pass 754; bible 12.0): `--act` is his dash, jump, guard or cut,
# pressed `--act-lead` frames before the picture, so no frame shows him standing through a tell.
# A guard wears a shield (a new game's hero owns none). The Likeness's rise keeps him held still.
GUARDIAN_MOMENTS = [
    ('wyrm-geyser-tell', 'haar/spring_of_haar', 'wyrm:geyser', '16,19', '760,300', 6, ['--act=dash,left', '--act-lead=5']),
    ('gnarlmaw-plunge-tell', 'heartwood/root_chamber', 'state:plunge_tell', '4,13', '640,330', 36, ['--boss-hp=0.5', '--act=dash,right', '--act-lead=5']),
    ('foreman-rockfall-tell', 'tower/foreman_hall', 'state:stunned', '8,19', '640,330', 30, ['--act=attack', '--act-lead=6']),
    ('foreman-pound-tell', 'tower/foreman_hall', 'state:pound_tell', '5,19', '560,300', 24, ['--wear=large_shield', '--act=guard', '--act-lead=10']),
    ('durgan-stomp-tell', 'tower/kettleforge_lift', 'state:slam_tell', '11,13', '760,330', 36, ['--focus=boss', '--act=jump', '--act-lead=10']),
    ('gloamweaver-drop-tell', 'haar/sunken_chapel', 'state:drop_tell', '30,10', '640,330', 20, ['--shot-attack=10']),
    ('snapcrown-vine-tell', 'boughs/crown_leaf', 'state:whip_tell', '12,19', '640,330', 30, ['--act=jump', '--act-lead=10']),
    ('snapcrown-vine-climb-tell', 'boughs/crown_leaf', 'state:whip_tell', '43,13', '640,330', 30, ['--act=jump', '--act-lead=10']),
    ('skyrend-dive-tell', 'spires/roost', 'state:dive_tell', '10,19', '760,400', 20, ['--act=dash,right', '--act-lead=5']),
    ('skyrend-shelter-throw-tell', 'spires/roost', 'state:volley_tell', '10,25', '760,400', 20, ['--wear=large_shield', '--act=guard', '--act-lead=10']),
    ('vorrund-leap-tell', 'vorrhallow/throne_hall', 'state:leap_tell', '50,22', '640,330', 24, ['--focus=boss', '--act=dash,left', '--act-lead=5']),
    ('vorrund-burst-tell', 'vorrhallow/throne_hall', 'state:burst_tell', '34,28', '640,330', 16, ['--boss-hp=0.15', '--act=dash,left', '--act-lead=5']),
    ('bark-captain-thrust-tell', 'boughs/thorn_yard', 'state:thrust_tell', '16,19', '640,330', 26, ['--act=guard', '--wear=large_shield', '--act-lead=10']),
    ('bark-captain-vault', 'boughs/thorn_yard', 'state:vault', '6,19', '640,330', 38, ['--boss-hp=0.4', '--act=dash,right', '--act-lead=5']),
    ('alpha-pounce', 'vorrhallow/alpha_den', 'state:pounce', '22,20', '640,330', 9, ['--focus=boss', '--wear=large_shield', '--act=guard', '--act-lead=8']),
    ('alpha-landing', 'vorrhallow/alpha_den', 'state:pounce', '22,20', '640,330', 28, ['--focus=boss', '--act=dash,left', '--act-lead=26']),
    ('alpha-charge', 'vorrhallow/alpha_den', 'state:charge', '14,20', '640,330', 20, ['--focus=boss', '--act=jump', '--act-lead=10']),
    ('matriarch-hex-tell', 'haar/hag_mire', 'state:hex_tell', '12,16', '640,330', 30, ['--focus=boss', '--act=jump', '--act-lead=10']),
    ('likeness-heavy-tell', 'vorrhallow/evercrown_gate', 'state:heavy_tell', '26,19', '640,330', 18, ['--boss-hp=0.5', '--wear=large_shield', '--act=guard', '--act-lead=10']),
    ('likeness-rise-tell', 'vorrhallow/evercrown_gate', 'state:rise', '8,15', '360,200', 18),
    ('warden-wave-tell', 'sunken/wellspring', 'state:wave_tell', '21,19', '760,400', 24, ['--act=jump', '--act-lead=10']),
    ('avatar-lunge-tell', 'evercrown/throne', 'state:lunge_tell', '37,19', '640,330', 20, ['--act=jump', '--act-lead=10']),
    ('core-beam-tell', 'evercrown/veins', 'beam:core', '31,11', '640,330', 6, ['--act=dash,left', '--act-lead=5']),
    ('heart-burst-tell', 'evercrown/heart', 'heart:burst', '30,20', '640,330', 20, ['--boss-hp=0.3', '--act=dash,left', '--act-lead=5']),
]


def fight_spot(grid, foe, gap=2):
    """The tile to stand the hero on to fight the first `foe` in a room: `gap` tiles to
    one side of it on the same floor, facing it. Returns (x, y, side) with side 1 when
    the foe is to the hero's right, or None when no such foe has room beside it."""
    w = max(len(r) for r in grid)
    g = [r.ljust(w) for r in grid]
    for y in range(1, len(g) - 1):
        for x in range(w):
            if g[y][x] != foe or g[y + 1][x] != '#':
                continue
            for side in (1, -1):
                xs = [x - side * d for d in range(1, gap + 2)]
                if all(0 < c < w - 1 and g[y][c] == '.' and g[y + 1][c] == '#' and g[y - 1][c] == '.' for c in xs):
                    return x - side * gap, y, side
    return None


def jobs():
    R = rooms()
    items = json.load(open(os.path.join(ROOT, 'data', 'items.json'), encoding='utf-8'))
    shops = json.load(open(os.path.join(ROOT, 'data', 'shops.json'), encoding='utf-8'))
    J = []   # (kind, out, callable)
    add = lambda kind, out, fn: J.append((kind, os.path.join(CAT, out), fn))
    for rid, h in R.items():
        # The hero stands near the room's middle, not at the door it is entered by
        # (bible 12.150): the pass 670 grade read every room with him at the far left.
        add('rooms', 'rooms/%s.jpg' % rid.replace('/', '__'), lambda o, rid=rid, h=h: shot(o, ['--room=' + rid, '--shot-at=%d,%d' % VIEWS.get(rid, floor_mid(h['grid']))], frames=50))
    seen = set()
    for rid, h in R.items():
        for n in h['npcs']:
            if n['id'] in seen:
                continue
            seen.add(n['id'])
            flags = ','.join(c for c in n['cond'].split() if not c.startswith('!'))
            # Stand the hero five tiles off to one side, away from a door at the room's edge.
            w = max(len(r) for r in h['grid'])
            hx = n['x'] + 5 if n['x'] + 5 < w - 3 else n['x'] - 5
            g = ['--room=' + rid, '--shot-at=%d,%d' % (hx, n['y'])] + (['--flags=' + flags] if flags else [])
            add('people', 'people/%s.png' % n['id'], lambda o, g=g, i=n['id']: shot(o, g, hero='72,72', scale=2, focus='npc:' + i, frames=50))
    for iid, it in items.items():
        k = it['kind']
        if k == 'blade':
            add('gear', 'gear/%s.png' % iid, lambda o, i=iid: shot(o, ['--room=hearthroot/plaza', '--wear=' + i, '--shot-pose=slash1:1'], hero='80,64', scale=2))
        elif k == 'shield':
            add('gear', 'gear/%s.png' % iid, lambda o, i=iid: shot(o, ['--room=hearthroot/plaza', '--wear=' + i, '--shot-pose=block:0'], hero='80,64', scale=2))
        elif k in ('armor', 'helmet'):
            add('gear', 'gear/%s.png' % iid, lambda o, i=iid: shot(o, ['--room=hearthroot/plaza', '--wear=' + i], hero='80,64', scale=2))
        elif k == 'dye':
            add('dyes', 'dyes/%s.png' % iid, lambda o, i=iid: shot(o, ['--room=hearthroot/plaza', '--dye=' + i], hero='64,64', scale=2))
    for rid, h in R.items():
        if h['boss'] in ('gnarlmaw', 'haar_wyrm', 'everbloom_veins'):
            # The Wyrm's hero stands on the grate over its cistern (the room's `grate:` header),
            # which the grid shows as an open pit: floor_mid would set him on the pit's bed.
            # In the veins he stands on the top ledge, beside the core (pass 878).
            g = ['--room=' + rid, '--shot-at=%d,%d' % ({'haar_wyrm': (30, 19), 'everbloom_veins': (31, 11)}.get(h['boss']) or floor_mid(h['grid']))]
            if h['boss'] == 'gnarlmaw':
                # Gnarlmaw spends most of the fight in the walls; at frame 330 its whole body lunges across the floor.
                add('arenas', 'guardians/gnarlmaw.png', lambda o, g=g: shot(o, g, frames=330))
            else:
                # The Haar Wyrm's reveal is dark until its heads are out (frame 520: all three, at rest).
                # Its box is taller: its body crouches at the lip of the cistern sunk in the floor.
                wyrm = h['boss'] == 'haar_wyrm'
                add('arenas', 'guardians/%s.png' % h['boss'], lambda o, g=g, f=(520 if wyrm else 240), box=('400,300' if wyrm else '400,240'): shot(o, g, hero=box, focus='boss', frames=f))
    for fid, rid, foe, when in FIGHTS:
        # A tell is shot from four tiles off, so the foe is not already touching the hero.
        spot = fight_spot(R[rid]['grid'], foe, 2 if when == 'hit' else 4) if rid in R else None
        if spot is None:
            add('fights', 'fights/%s.png' % fid, lambda o, rid=rid, foe=foe: 'FAIL %s (no %s with floor beside it in %s)' % (os.path.relpath(o, CAT), foe, rid))
            continue
        g = ['--room=' + rid, '--shot-at=%d,%d' % spot[:2]] + (['--face-left'] if spot[2] < 0 else [])
        # A fight frame is the game as played, so it keeps the HUD (ui, the whole
        # window; bible 12.0, pass 600): the pass 595 grade found none in the frames.
        if when == 'hit':
            # A real swing: the smear, the spark and the foe's flash share the frame.
            # One frame after the smear shows (pass 621): the flash is 0.08 s long and
            # the blade travels 0.03 s into it, so two frames on it had just ended.
            add('fights', 'fights/%s.png' % fid, lambda o, g=g: shot(o, g + ['--shot-attack=24'], when='hit', after=1, frames=600, ui=''))
        else:
            # The hero raises his guard as the wind-up starts (pass 754): the answer a player gives.
            add('fights', 'fights/%s.png' % fid, lambda o, g=g: shot(o, g + ['--wear=small_shield', '--act=guard'], when='tell', after=4, frames=600, ui=''))
    # A code-drawn guardian's wind-up (its tint is the wash, TELL_WASH, with no rim):
    # the hero stands mid-floor and the frame is cropped around the guardian.
    for fid, rid in GUARDIAN_TELLS:
        if rid in R:
            g = ['--room=' + rid, '--shot-at=%d,%d' % floor_mid(R[rid]['grid'])]
            add('fights', 'fights/%s.png' % fid, lambda o, g=g: shot(o, g + ['--wear=small_shield', '--act=guard'], when='tell', after=4, hero='400,240', focus='boss', frames=900))
    for fid, rid, when, at, box, *more in GUARDIAN_MOMENTS:
        if rid in R:
            g = ['--room=' + rid, '--shot-at=' + at] + (more[1] if len(more) > 1 else [])
            after = more[0] if more else 1
            add('fights', 'fights/%s.png' % fid, lambda o, g=g, when=when, box=box, after=after: shot(o, g, when=when, after=after, hero=box, frames=2400))
    keeper = {}
    for rid, h in R.items():
        for n in h['npcs']:
            keeper.setdefault(n['id'], (rid, n))
    npcs = json.load(open(os.path.join(ROOT, 'data', 'npcs.json'), encoding='utf-8'))
    for sid in shops:
        who = next((nid for nid, v in npcs.items() if v.get('shop') == sid and nid in keeper), None)
        if who is None:
            continue
        rid, n = keeper[who]
        flags = ','.join(c for c in n['cond'].split() if not c.startswith('!'))
        g = ['--room=' + rid, '--shot-at=%d,%d' % (n['x'] + 2, n['y']), '--open=shop:' + sid, '--gold=5000'] + (['--flags=' + flags] if flags else [])
        add('shops', 'shops/%s.jpg' % sid, lambda o, g=g: shot(o, g, ui='', frames=50))
    return J


def main():
    if 'things' in ONLY or not ONLY:
        if REDO or not glob.glob(os.path.join(CAT, 'foes', '*.png')):
            t0 = time.time()
            code, err = godot('res://workbench/capture/things.tscn', ['--out=' + fwd(os.path.join(CAT, '_things'))], timeout=300)
            for sub in ('foes', 'pickups'):
                src = os.path.join(CAT, '_things', sub)
                for f in glob.glob(os.path.join(src, '*.png')):
                    os.makedirs(os.path.join(CAT, sub), exist_ok=True)
                    shutil.move(f, os.path.join(CAT, sub, os.path.basename(f)))
            shutil.rmtree(os.path.join(CAT, '_things'), ignore_errors=True)
            print('things: exit %s in %.0fs' % (code, time.time() - t0), flush=True)
    todo = [(k, o, fn) for k, o, fn in jobs() if (not ONLY or k in ONLY) and (REDO or not os.path.exists(o))]
    print('%d pictures to capture with %d at a time' % (len(todo), JOBS), flush=True)
    t0 = time.time()
    with cf.ThreadPoolExecutor(JOBS) as pool:
        for i, msg in enumerate(pool.map(lambda j: j[2](j[1]), todo), 1):
            print('[%d/%d %.0fs] %s' % (i, len(todo), time.time() - t0, msg), flush=True)


if __name__ == '__main__':
    main()
