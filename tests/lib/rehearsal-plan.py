#!/usr/bin/env python3
"""usage: rehearsal-plan.py <match|plan|moved> [options]

The package side of tests/upgrade-rehearsal.sh, read off sync databases without pacman,
so the Mac runs it too. A record is a host's `pacman -Q` as its last harvest wrote it
(inventory/<host>/packages/versions.lock). The Arch Linux Archive keeps each day's core,
extra and multilib under <archive>/repos/YYYY/MM/DD/, and every package file it ever
served under <archive>/packages/.

  match --record FILE --around DAY
        the Archive day the record matches best: the day on which the most recorded
        versions are the repos' own. The record holds no date, so the search starts at
        DAY and walks a day at a time toward fewer mismatches (later while more recorded
        versions are ahead of the repos, earlier otherwise), turning back after 3 days
        without a better match and stopping 30 days out. Prints "DAY SAME OTHER ABSENT",
        and a line per day read on stderr.
  plan --record FILE --day DAY --out DIR [--explicit FILE] [--dram-db FILE]
       [--declared FILE] [--mirror URL]
        what the replica installs, as lists in DIR: official.txt (the names that day's
        repos have), exact.txt ("name version arch": the recorded version where that
        day's differs, from the Archive's packages), dram.txt (recorded names only [dram]
        has, and the [dram] names of --declared, the host's declared set), gone.txt
        ("name version": in neither), explicit.txt and deps.txt (the install reasons,
        from --explicit, its `pacman -Qqe`). Prints the plan. With --mirror it also
        prints the record against today's repos there: what pacman -Syu would move,
        the names worth a rehearsal first.
  moved --before FILE --after FILE
        two `pacman -Q` listings of one system: what moved between them, on two lines,
        the counts, then the names among them worth a rehearsal.

  --archive URL   the Archive (default https://archive.archlinux.org)
  --cache DIR     where its databases are kept, one folder per day; they never change, so
                  each is downloaded once (default $XDG_CACHE_HOME/dram/archive, else
                  ~/.cache/dram/archive)
  -h, --help      this text

needs:  python3 3.14 or later, which reads the zstd database of [dram]; the network for
        the Archive and the mirror, until their databases are cached
alone:  no: it loads bin/check-pkgnames.py (the database reader) and bin/check-pkgdeps.py
        (alpm's vercmp)
here:   tests/upgrade-rehearsal.sh, for its plan, its --dry-run and its verdict
exit:   0 ok · 1 a database or a file cannot be read, or the Archive has no matching day ·
        2 bad usage
see:    tests/upgrade-rehearsal.sh, tests/README.md
"""
# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

import datetime
import importlib.util
import os
import sys
import tarfile
import time
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ARCHIVE = "https://archive.archlinux.org"
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache"), "dram", "archive")
WALK = 30  # days the search goes each way at most
PATIENCE = 3  # days in a row without a better match before it turns back
SHOWN = 8  # names listed before "and N more"
# the names whose move is worth a rehearsal on its own, in the order they are listed: the
# kernels, the boot chain, the driver, the compositor and its libraries, then the rest
# (docs/records/handbook/04-update-version-rollback.md §4)
RISKY = ("linux", "linux-lts", "systemd", "glibc", "mkinitcpio", "sbctl", "snapper", "refind",
         "pacman", "nvidia-open", "nvidia-open-lts", "nvidia-utils", "mesa", "hyprland",
         "gamescope", "steam", "pipewire", "ly")
RISKY_PREFIXES = ("nvidia-", "lib32-nvidia-", "hypr", "aquamarine")
TAKES = ("--record", "--around", "--day", "--out", "--explicit", "--dram-db", "--declared",
         "--mirror", "--archive", "--cache", "--before", "--after")
NEEDS = {"match": ("record", "around"), "plan": ("record", "day", "out"), "moved": ("before", "after")}


def usage(code):
    if code == 0:
        print(__doc__.strip())
    else:
        print(__doc__.splitlines()[0], file=sys.stderr)
    sys.exit(code)


def fail(msg):
    print("error: %s" % msg, file=sys.stderr)
    sys.exit(1)


def load(name):
    """bin/<name> as a module, as bin/check-pkgdeps.py loads bin/check-pkgnames.py."""
    sys.dont_write_bytecode = True  # the load leaves no bin/__pycache__/ behind
    path = os.path.join(ROOT, "bin", name)
    spec = importlib.util.spec_from_file_location(name[:-3].replace("-", "_"), path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def day_of(s):
    try:
        return datetime.date.fromisoformat(s) if len(s) == 10 else None
    except ValueError:
        return None


def parse(argv):
    if not argv or argv[0] not in NEEDS:
        usage(0 if argv and argv[0] in ("-h", "--help") else 2)
    cmd, opts, i = argv[0], {"archive": ARCHIVE, "cache": CACHE}, 1
    while i < len(argv):
        a = argv[i]
        if a in ("-h", "--help"):
            usage(0)
        if a not in TAKES or i + 1 >= len(argv):
            usage(2)
        opts[a[2:].replace("-", "_")] = argv[i + 1]
        i += 2
    if any(k not in opts for k in NEEDS[cmd]):
        usage(2)
    for k in ("around", "day"):
        if k in opts:
            opts[k] = day_of(opts[k])
            if opts[k] is None:
                usage(2)
    opts["archive"] = opts["archive"].rstrip("/")
    return cmd, opts


# --- reading --------------------------------------------------------------------------------
def read_record(path):
    """[(name, version)] of a `pacman -Q` listing, in its order."""
    try:
        with open(path, encoding="utf-8") as f:
            return [tuple(line.split()[:2]) for line in f if len(line.split()) >= 2]
    except OSError as e:
        fail("cannot read %s: %s" % (path, e))


def read_names(path):
    """The first word of each line of <path>, as a set; an empty set without a path."""
    if not path:
        return set()
    try:
        with open(path, encoding="utf-8") as f:
            return {line.split()[0] for line in f if line.split() and not line.startswith("#")}
    except OSError as e:
        fail("cannot read %s: %s" % (path, e))


def read_db(pn, path, repo, into):
    """Each package of a sync database into <into>: name -> (version, arch, csize, isize,
    repo). A name another repo already gave is kept, as pacman takes the first repo."""
    for p in pn.packages(path):
        name = (p.get("%NAME%") or [""])[0]
        if name and name not in into:
            into[name] = ((p.get("%VERSION%") or [""])[0], (p.get("%ARCH%") or ["x86_64"])[0],
                          int((p.get("%CSIZE%") or ["0"])[0]), int((p.get("%ISIZE%") or ["0"])[0]), repo)


def archive_day(pn, opts, day):
    """That day's core, extra and multilib as one map, or None when the Archive has no such
    day. Each database is downloaded once into the cache: an Archive day never changes."""
    folder = os.path.join(opts["cache"], day.isoformat())
    pkgs = {}
    for repo in pn.REPOS:
        path = os.path.join(folder, repo + ".db")
        if not os.path.exists(path):
            os.makedirs(folder, exist_ok=True)
            url = "%s/repos/%s/%s/os/x86_64/%s.db" % (opts["archive"], day.strftime("%Y/%m/%d"), repo, repo)
            try:
                with urllib.request.urlopen(url, timeout=120) as r, open(path + ".part", "wb") as out:
                    out.write(r.read())
            except urllib.error.HTTPError as e:
                if e.code == 404:
                    return None
                fail("%s: %s" % (url, e))
            except OSError as e:
                fail("%s: %s" % (url, e))
            os.replace(path + ".part", path)
        try:
            read_db(pn, path, repo, pkgs)
        except (OSError, tarfile.TarError) as e:
            fail("cannot read %s: %s (delete it to download it again)" % (path, e))
    return pkgs


def read_dram(pn, path):
    """The [dram] database (zstd: Python 3.14 reads it): name -> (version, arch, csize, isize)."""
    pkgs = {}
    if not path:
        return pkgs
    try:
        read_db(pn, path, "dram", pkgs)
    except (OSError, tarfile.TarError) as e:
        fail("cannot read [dram]'s database %s: %s (Python 3.14 or later reads zstd)" % (path, e))
    return pkgs


# --- printing -------------------------------------------------------------------------------
def gib(n):
    return "%.1f GiB" % (n / 2**30)


def listed(items, fmt):
    shown = [fmt(x) for x in items[:SHOWN]]
    more = len(items) - SHOWN
    return ", ".join(shown) + (", and %d more" % more if more > 0 else "")


def risky(name):
    return name in RISKY or name.startswith(RISKY_PREFIXES)


def hot(moves):
    """The moves of the names worth a rehearsal, RISKY's order first, then by name."""
    rank = {n: i for i, n in enumerate(RISKY)}
    return sorted((m for m in moves if risky(m[0])), key=lambda m: (rank.get(m[0], len(RISKY)), m[0]))


# --- match ----------------------------------------------------------------------------------
def tally(pd, record, pkgs):
    """(same, other, absent, ahead): versions that day's repos have, have otherwise, lack,
    and of the other ones those the record has newer."""
    same = other = absent = ahead = 0
    for name, version in record:
        p = pkgs.get(name)
        if p is None:
            absent += 1
        elif p[0] == version:
            same += 1
        else:
            other += 1
            if pd.vercmp(version, p[0]) > 0:
                ahead += 1
    return same, other, absent, ahead


def match(pn, pd, opts):
    record = read_record(opts["record"])
    today = datetime.datetime.now(datetime.timezone.utc).date()
    seen = {}

    def score(day):
        if day not in seen:
            pkgs = archive_day(pn, opts, day)
            seen[day] = tally(pd, record, pkgs) if pkgs else None
            t = seen[day]
            print("  %s: %s" % (day, "%d of %d at the recorded version" % (t[0], len(record)) if t else "not in the Archive"),
                  file=sys.stderr)
        return seen[day]

    start = min(opts["around"], today)
    s = score(start)
    for _ in range(WALK):
        if s is not None:
            break
        start -= datetime.timedelta(days=1)
        s = score(start)
    if s is None:
        fail("the Archive has no day within %d days before %s" % (WALK, opts["around"]))
    best = (s[0], start)
    first = 1 if s[3] > s[1] - s[3] else -1  # more recorded versions ahead: the host synced later
    for step in (first, -first):
        day, misses, improved = start, 0, False
        for _ in range(WALK):
            day += datetime.timedelta(days=step)
            if day > today:
                break
            t = score(day)
            if t is None:
                continue
            if t[0] > best[0]:
                best, misses, improved = (t[0], day), 0, True
            else:
                misses += 1
                if misses >= PATIENCE:
                    break
        if improved:
            break
    t = seen[best[1]]
    print("%s %d %d %d" % (best[1].isoformat(), t[0], t[1], t[2]))


# --- plan -----------------------------------------------------------------------------------
def write(out, name, lines):
    with open(os.path.join(out, name), "w", encoding="utf-8") as f:
        f.write("".join(line + "\n" for line in lines))


def plan(pn, pd, opts):
    record = read_record(opts["record"])
    names = {n for n, _ in record}
    day = opts["day"]
    pkgs = archive_day(pn, opts, day)
    if pkgs is None:
        fail("the Archive has no %s" % day)
    dram = read_dram(pn, opts.get("dram_db"))
    declared = read_names(opts.get("declared"))
    explicit = read_names(opts.get("explicit"))

    official, exact, from_dram, gone = [], [], [], []
    for n, v in record:
        p = pkgs.get(n)
        if p is not None:
            official.append(n)
            if p[0] != v:
                exact.append((n, v, p[1], p[0]))
        elif n in dram:
            from_dram.append((n, v, dram[n][0]))
        else:
            gone.append((n, v))
    more = sorted((declared & set(dram)) - names)

    os.makedirs(opts["out"], exist_ok=True)
    write(opts["out"], "official.txt", official)
    write(opts["out"], "exact.txt", ["%s %s %s" % (n, v, a) for n, v, a, _ in exact])
    write(opts["out"], "dram.txt", [n for n, _, _ in from_dram] + more)
    write(opts["out"], "gone.txt", ["%s %s" % (n, v) for n, v in gone])
    write(opts["out"], "explicit.txt", sorted(names & explicit))
    write(opts["out"], "deps.txt", sorted(names - explicit))

    size = sum(pkgs[n][2] for n in official)
    isize = sum(pkgs[n][3] for n in official)
    dsize = sum(dram[n][2] for n in [x[0] for x in from_dram] + more)
    print("the replica, from the Archive of %s (%d recorded packages):" % (day, len(record)))
    print("  %4d at the recorded version in that day's repos" % (len(official) - len(exact)))
    if exact:
        print("  %4d at another version there, then the recorded one from the Archive's packages:" % len(exact))
        print("       " + listed(exact, lambda x: "%s %s (there %s)" % (x[0], x[1], x[3])))
    if from_dram or more:
        differ = [x for x in from_dram if x[1] != x[2]]
        print("  %4d from [dram], as built today%s" % (len(from_dram) + len(more),
              ": %d of them at another version than recorded" % len(differ) if differ else ""))
        if differ:
            print("       " + listed(differ, lambda x: "%s %s (now %s)" % x))
        if more:
            print("       and %d the host declares but its record lacks: %s" % (len(more), listed(more, str)))
    elif not opts.get("dram_db"):
        print("     - [dram] left out: no database to read")
    if gone:
        print("  %4d in neither, tried from the Archive's packages: %s" % (len(gone), listed(gone, lambda x: "%s %s" % x)))
    print("  download: %s from the Archive and %s from [dram]; installed: %s (that day's sizes)"
          % (gib(size), gib(dsize), gib(isize)))
    if opts.get("mirror"):
        against_today(pn, pd, record, opts["mirror"].rstrip("/"), dram)


def against_today(pn, pd, record, mirror, dram):
    """The record against today's repos at <mirror> and today's [dram]."""
    if pn.unreachable(mirror):
        print("the record against today's repos: left out (archlinux.org is unreachable from this LAN)")
        return
    now = {}
    try:
        os.makedirs(pn.CACHE, exist_ok=True)
        for repo in pn.REPOS:
            read_db(pn, pn.fetch(mirror, repo, pn.CACHE, False), repo, now)
    except (OSError, tarfile.TarError) as e:
        print("the record against today's repos: left out (%s: %s)" % (mirror, e))
        return
    when = time.strftime("%Y-%m-%d %H:%M", time.localtime(os.path.getmtime(os.path.join(pn.CACHE, "core.db"))))
    up, down, left, size = [], [], [], 0
    for n, v in record:
        p = now.get(n) or dram.get(n)
        if p is None:
            left.append(n)
            continue
        c = pd.vercmp(p[0], v)
        if c > 0:
            up.append((n, v, p[0]))
            size += p[2]
        elif c < 0:
            down.append((n, v, p[0]))
    print("the record against today's repos (%s, databases of %s) and [dram]:" % (mirror, when))
    print("  %d of %d would upgrade, %s to download" % (len(up), len(record), gib(size)))
    if down:
        print("  recorded versions newer than today's, %d: %s" % (len(down), listed(down, lambda x: "%s %s (now %s)" % x)))
    if left:
        print("  left the repos and [dram], and stay as they are, %d: %s" % (len(left), listed(left, str)))
    first = hot(up)
    print("  worth a rehearsal: %s" % (listed(first, lambda x: "%s %s -> %s" % x) if first else "none of the names that are"))


# --- moved ----------------------------------------------------------------------------------
def moved(pd, opts):
    before = dict(read_record(opts["before"]))
    after = dict(read_record(opts["after"]))
    both = [n for n in after if n in before and after[n] != before[n]]
    up = [(n, before[n], after[n]) for n in both if pd.vercmp(after[n], before[n]) > 0]
    down = [(n, before[n], after[n]) for n in both if pd.vercmp(after[n], before[n]) < 0]
    new = sorted(set(after) - set(before))
    gone = sorted(set(before) - set(after))
    print("%d upgraded, %d downgraded, %d new, %d removed" % (len(up), len(down), len(new), len(gone)))
    first = hot(up + down)
    print("among them: %s" % (listed(first, lambda x: "%s %s -> %s" % x) if first else "none of the names worth a rehearsal"))


def main():
    cmd, opts = parse(sys.argv[1:])
    pd = load("check-pkgdeps.py")
    if cmd == "moved":
        moved(pd, opts)
        return
    pn = load("check-pkgnames.py")
    if cmd == "match":
        match(pn, pd, opts)
    else:
        plan(pn, pd, opts)


if __name__ == "__main__":
    main()
