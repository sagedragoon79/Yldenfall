#!/usr/bin/env python3
"""The remote workbench: a private claude.ai artifact, a copy of the local one that Sean can open anywhere.

An artifact can't reach this PC, so Claude carries the changes with its artifact tools; this script does the rest.
  python workbench/remote.py stage            build the site in workbench/.remote/site and list what changed
  python workbench/remote.py notes FILE       add the notes in FILE (a saved db_list of "notes") to notes.json
  python workbench/remote.py published        after a successful publish: remember what is now up
The steps, and the artifact's slug, are in workbench/REMOTE.md. Only pictures the game's own capture scripts made and
top-level files in shots/ go up; never point it at docs/reference or a third-party pack.
"""
import concurrent.futures, hashlib, json, os, re, shutil, subprocess, sys, time, urllib.parse
import server

HERE = server.HERE
OUT = os.path.join(HERE, '.remote')
SITE = os.path.join(OUT, 'site')
DONE = os.path.join(OUT, 'published.json')     # path: sha256, as of the last publish
SEEN = os.path.join(OUT, 'notes_seen.json')   # ids of remote notes brought in before, so one removed here stays removed
MAX_FILES, MAX_BYTES = 200, 40 * 1024 * 1024   # one publish takes 256 files and 64 MiB
HEAD = ('<meta name="wb-remote" content="1"><meta name="claude:search" content="A workbench for a game in progress: what is '
        'being built now, the queue, grades, screenshots, clips and a searchable picture catalog, with a box to leave notes '
        'for the build. Dark, with a side rail of tabs. Also called a build dashboard.">')


def read(path, none):
    try:
        with open(path, encoding='utf-8') as f: return json.load(f)
    except FileNotFoundError: return none

def write(path, value):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + '.tmp', 'w', encoding='utf-8', newline='\n') as f: json.dump(value, f, indent=1, ensure_ascii=False)
    os.replace(path + '.tmp', path)

def put(src, rel):
    dst = os.path.join(SITE, *rel.split('/'))
    os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copyfile(src, dst)

def safe(name):
    return re.sub(r'[^A-Za-z0-9._-]+', '-', name)

def imported():
    return sorted(set(read(SEEN, [])) | {n['id'] for n in server.notes()})

def pictures(value):
    """Every picture path the catalogue names, wherever it sits in a row."""
    if isinstance(value, dict): value = list(value.values())
    if isinstance(value, list):
        for v in value: yield from pictures(v)
    elif isinstance(value, str) and re.search(r'\.(png|jpe?g|gif|webp)$', value, re.I) and '..' not in value:
        if os.path.isfile(os.path.join(server.CAT, value)): yield value

def top_shots(n=16):
    """The newest pictures at the top of shots/ (folders there hold working footage), those waiting on Sean first."""
    base, L = server.SHOTS[0], []
    if os.path.isdir(base):
        L = [(os.path.getmtime(os.path.join(base, f)), f) for f in os.listdir(base) if f.lower().endswith(('.png', '.jpg', '.jpeg'))]
    L.sort(reverse=True)
    wait = [x for x in L if 'for-approval' in x[1] or 'posterized' in x[1]]
    return [(t, f, True) for t, f in wait] + [(t, f, False) for t, f in L if (t, f) not in wait][:n]

def mp4(src):
    """A clip as MP4 (a tenth of its GIF), encoded once and kept until the clip changes. Returns the file to publish."""
    if not src.lower().endswith('.gif'): return src
    try: import imageio_ffmpeg
    except ImportError: return src   # pip install imageio-ffmpeg makes the clips small; the GIF still plays
    st = os.stat(src)
    dst = os.path.join(OUT, 'clips', '%s-%d-%d.mp4' % (safe(os.path.basename(src)[:-4]), st.st_mtime, st.st_size))
    if not os.path.exists(dst):
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        tmp = dst[:-4] + '.part.mp4'
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', src, '-an', '-threads', '2', '-vf', 'scale=trunc(iw/2)*2:trunc(ih/2)*2',
                        '-c:v', 'libx264', '-crf', '22', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', tmp], check=True)
        os.replace(tmp, dst)
    return dst

def clip_files(n=12):
    """The newest clips, from the clips folder and the top of shots/ (review films land there)."""
    L = []
    for base in (server.CLIPS, server.SHOTS[0]):
        if os.path.isdir(base): L += [(os.path.getmtime(os.path.join(base, f)), os.path.join(base, f)) for f in os.listdir(base) if f.lower().endswith(('.gif', '.mp4', '.webm'))]
    return sorted(L, reverse=True)[:n]

def stage():
    shutil.rmtree(SITE, ignore_errors=True); os.makedirs(SITE)
    now = time.time()
    with open(os.path.join(HERE, 'index.html'), encoding='utf-8') as f: page = f.read()
    page = page.replace('<title>Workbench</title>', '<title>%s workbench</title>%s' % (server.CFG.get('game', 'Game'), HEAD), 1)
    assert 'wb-remote' in page, 'index.html has lost the <title> that marks the remote copy'
    with open(os.path.join(SITE, 'index.html'), 'w', encoding='utf-8', newline='\n') as f: f.write(page)
    write(os.path.join(SITE, 'config.json'), {k: server.CFG.get(k) for k in ('game', 'theme')})
    cat = read(os.path.join(server.CAT, 'catalog.json'), {})
    write(os.path.join(SITE, 'catalog.json'), cat)
    for p in sorted(set(pictures(cat))): put(os.path.join(server.CAT, p), 'cat/' + p)
    shots = []
    for t, f, waiting in top_shots():
        put(os.path.join(server.SHOTS[0], f), 'shot/' + safe(f))
        shots.append({'url': 'shot/' + safe(f), 'name': ('Waiting on you: ' if waiting else '') + f, 'age': int(now - t)})
    found = clip_files()
    with concurrent.futures.ThreadPoolExecutor(3) as pool: ready = list(pool.map(lambda c: mp4(c[1]), found))
    clips = []
    for (t, src), done in zip(found, ready):
        stem, ext = safe(os.path.splitext(os.path.basename(src))[0]), os.path.splitext(done)[1].lower()
        put(done, 'clip/' + stem + ext)
        clips.append({'url': 'clip/' + stem + ext, 'name': stem + ext, 'video': ext != '.gif', 'age': int(now - t)})
    write(os.path.join(SITE, 'state.json'), {**server.state(), 'shots': shots, 'clips': clips, 'running': [], 'ts': now, 'imported': imported()})
    changes()

def hashes():
    out = {}
    for root, _, fs in os.walk(SITE):
        for f in fs:
            p = os.path.join(root, f)
            with open(p, 'rb') as h: out[os.path.relpath(p, SITE).replace(os.sep, '/')] = hashlib.sha256(h.read()).hexdigest()
    return out

def changes():
    """Splits what changed into publishes that fit the limits. The page and its data go last, once their pictures are up."""
    new, old = hashes(), read(DONE, {})
    late = ('index.html', 'config.json', 'catalog.json', 'state.json')
    todo = sorted((p for p in new if new[p] != old.get(p)), key=lambda p: (p in late, p))
    batches, size = [[]], 0
    for p in todo:
        b = os.path.getsize(os.path.join(SITE, *p.split('/')))
        if batches[-1] and (len(batches[-1]) >= MAX_FILES or size + b > MAX_BYTES): batches.append([]); size = 0
        batches[-1].append({'as': p, 'path': os.path.join(SITE, *p.split('/')).replace(os.sep, '/')}); size += b
    out = {'publishes': [b for b in batches if b], 'remove': sorted(set(old) - set(new))}
    write(os.path.join(OUT, 'changes.json'), out)
    total = sum(os.path.getsize(f['path']) for b in batches for f in b)
    print('%d of %d files changed (%.1f MB), %d to remove, %d publish(es): %s' % (len(todo), len(new), total / 1e6, len(out['remove']), len(out['publishes']), os.path.join(OUT, 'changes.json')))

def rows(text):
    """The documents in a saved db_list: one JSON object a line, or one JSON value holding them all."""
    try: whole = json.loads(text)
    except ValueError: whole = None
    if isinstance(whole, list): return whole
    if isinstance(whole, dict) and 'data' not in whole:
        for k in ('documents', 'docs', 'items'):
            if isinstance(whole.get(k), list): return whole[k]
        return []
    out = []
    for line in text.splitlines():
        try: d = json.loads(line)
        except ValueError: continue
        if isinstance(d, dict) and 'id' in d and isinstance(d.get('data'), dict): out.append(d)
    return out

def add_notes(path):
    with open(path, encoding='utf-8') as f: docs = rows(f.read())
    L, seen = server.notes(), imported()
    new = []
    for d in docs:
        n, i = d.get('data') or {}, str(d.get('id', ''))
        text = str(n.get('text', '')).strip()[:4000]
        if not text or not i or i in seen: continue
        try: ts = float(n.get('ts'))
        except (TypeError, ValueError): ts = time.time()
        new.append({'id': i, 'at': str(n.get('at', ''))[:20], 'ts': ts, 'kind': str(n.get('kind', 'Note'))[:20], 'on': str(n.get('on', 'General'))[:120],
                    'tab': str(n.get('tab', ''))[:30], 'ref': str(n.get('ref', ''))[:120], 'text': text, 'status': 'new', 'reply': ''})
    new.sort(key=lambda n: n['ts'])
    if new:
        server.save_notes(L + new)
        write(SEEN, sorted(set(read(SEEN, [])) | {n['id'] for n in new}))
    print('%d new note(s) from the remote workbench' % len(new))

if __name__ == '__main__':
    what = sys.argv[1] if len(sys.argv) > 1 else ''
    if what == 'stage': stage()
    elif what == 'notes' and len(sys.argv) > 2: add_notes(sys.argv[2])
    elif what == 'published': write(DONE, hashes()); print('remembered')
    else: sys.exit(__doc__)
