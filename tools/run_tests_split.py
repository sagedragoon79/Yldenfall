#!/usr/bin/env python3
"""Runs the whole test suite in parts, several at a time (pass 781).

    GODOT=<godot binary> python3 tools/run_tests_split.py [--jobs=12] [--logs=DIR]

Each part is its own headless game with its own user:// folder, so parts cannot
touch each other's saves (or yours). The long walks and soaks get a part each and
start first. The tests that time a frame or a load run last, three at a time, on a
machine the rest has left. At the end it checks that every test in the suites ran
and passed, that the soaks add up to the runner's floor, and that between them the
parts played every sound in assets/sfx. CI runs it too since pass 838.
"""
import concurrent.futures as cf
import os
import re
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GROUPS = 44
TIMED_JOBS = min(3, max(1, (os.cpu_count() or 4) - 2))
PART_TIMEOUT = 2400
# These suites hold single tests that take minutes: each test is a part of its own.
LONG = re.compile(r"test_(soak|room_|pogo_routes|stillstone_climbs)")
# Tests in test_soak.gd that hold a time budget, by name or by reading the clock themselves.
TIMED = re.compile(r"(_lean$|cheap|budget)")
CLOCK = "Time.get_ticks_usec()"


def option(name, default):
    for a in sys.argv[1:]:
        if a.startswith(f"--{name}="):
            return a.split("=", 1)[1]
    return default


def suites():
    runner = (ROOT / "tests/test_runner.gd").read_text(encoding="utf8")
    for path in re.findall(r'preload\("res://(tests/[^"]+)"\)', runner):
        yield path, re.findall(r"^func (test_\w+)", (ROOT / path).read_text(encoding="utf8"), re.M)


def body(path, test):
    text = (ROOT / path).read_text(encoding="utf8")
    return re.split(r"^func ", text.split(f"func {test}(", 1)[1], maxsplit=1, flags=re.M)[0]


def parts():
    alone, timed, rest = [], [], []
    for path, tests in suites():
        for t in tests:
            if path.endswith("test_soak.gd") and (TIMED.search(t) or CLOCK in body(path, t)):
                timed.append([t])
            elif LONG.search(path):
                alone.append([t])
            else:
                rest.append(t)
    # Dealt out like cards, so a slow suite's tests don't land in one part.
    return alone + [rest[i::GROUPS] for i in range(GROUPS)], timed


def run(godot, logs, number, tests):
    home = logs / f"home-{number:03d}"
    home.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, APPDATA=str(home), XDG_DATA_HOME=str(home))
    cmd = [godot, "--headless", "--path", str(ROOT), "--fixed-fps", "60", "res://tests/test_runner.tscn",
           "--", "--filter=" + ",".join("=" + t for t in tests)]
    log = logs / f"part-{number:03d}.log"
    start = time.time()
    with open(log, "w", encoding="utf8") as f:
        try:
            code = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, env=env, timeout=PART_TIMEOUT).returncode
        except subprocess.TimeoutExpired:
            code = -1
    return number, tests, code, log.read_text(encoding="utf8", errors="replace"), time.time() - start


def main():
    godot = os.environ.get("GODOT", "godot")
    jobs = int(option("jobs", str(min(12, max(1, (os.cpu_count() or 4) - 4)))))
    logs = Path(option("logs", "") or tempfile.mkdtemp(prefix="yldenfall-tests-")).resolve()
    logs.mkdir(parents=True, exist_ok=True)
    print(f"logs: {logs}", flush=True)
    subprocess.run([godot, "--headless", "--path", str(ROOT), "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    first, timed = parts()
    verdict, failures, times = {}, [], []
    soak = 0.0
    unheard = None
    checks = 0
    number = 0
    start = time.time()
    lock = threading.Lock()
    for batch, workers in ((first, jobs), (timed, TIMED_JOBS)):
        with cf.ThreadPoolExecutor(workers) as pool:
            waiting = []
            for tests in batch:
                number += 1
                waiting.append(pool.submit(run, godot, logs, number, tests))
            for done in cf.as_completed(waiting):
                n, tests, code, out, took = done.result()
                with lock:
                    for word, name in re.findall(r"^(PASS|FAIL) (test_\w+)", out, re.M):
                        verdict[name] = word
                    m = re.search(r"^Soak: \d+ tests played ([\d.]+) minutes", out, re.M)
                    soak += float(m.group(1)) if m else 0.0
                    m = re.search(r"^Unheard: (.*)$", out, re.M)
                    if m:
                        silent = set(filter(None, m.group(1).strip().split(",")))
                        unheard = silent if unheard is None else unheard & silent
                    m = re.search(r"^(\d+) checks passed, (\d+) failed", out, re.M)
                    checks += int(m.group(1)) if m else 0
                    times.append((took, n, tests[0] if len(tests) == 1 else f"{len(tests)} tests"))
                    if code != 0:
                        why = re.findall(r"^  - .*", out, re.M) or [f"  - no result (exit {code}): {tests[:3]}"]
                        failures += why
                        print(f"FAILED part {n} ({took:.0f} s)\n" + "\n".join(why), flush=True)
        print(f"{len(batch)} parts, {workers} at a time: {(time.time() - start) / 60:.1f} min so far", flush=True)
    every = [t for _, tests in suites() for t in tests]
    missing = [t for t in every if t not in verdict]
    if missing:
        failures.append(f"  - {len(missing)} tests never finished: {missing[:10]}")
    floor = int(re.search(r"SOAK_FLOOR_MINUTES := (\d+)", (ROOT / "tests/test_runner.gd").read_text(encoding="utf8")).group(1))
    if soak < floor:
        failures.append(f"  - the soaks played {soak:.1f} minutes of the game, under the floor of {floor}")
    if unheard is None or unheard:
        failures.append(f"  - no part played these sounds in assets/sfx: {sorted(unheard or [])}" if unheard else "  - no part said what it heard")
    print("slowest: " + ", ".join(f"{name} {took:.0f} s" for took, _, name in sorted(times, reverse=True)[:6]))
    passed = sum(1 for t in every if verdict.get(t) == "PASS")
    print(f"{passed} of {len(every)} tests passed, {checks} checks, soaks {soak:.1f} min, {(time.time() - start) / 60:.1f} min")
    print("\n".join(failures))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
