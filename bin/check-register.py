#!/usr/bin/env python3
"""usage: check-register.py [--rollout] [--list] [--today YYYY-MM-DD]

Checks packages/register.tsv, the machine-readable half of decisions/0013: every
name this repo installs must carry a verdict against the three rules (FOSS,
Origin, Community). Names come from four places: the pacman lists
(packages/*.txt + packages/roles/*.txt), the [dram] install set
(pkgbuilds/manifest.txt minus pkgbuilds/BUILD-ONLY), the Flatpak apps
(packages/flatpak/<role>.txt, read by system/flatpak-setup.sh) and the Nix
user layer (home.packages lists, programs.* and ${pkgs.<name>} references in
modules/*.nix). A row named manual:<name> is what no list declares: a launcher a
script installs, a game through Steam, an editor extension, or what must never
be installed by any route. Its verdict and its waiver date count like any other
row's, and it needs no list to declare it. The Mac's Homebrew list,
packages/brew/Brewfile, is read as brew:<formula> and cask:<cask>, and it declares
the two names it stands on, macos and homebrew; a Mac name fails on a missing row,
a fail verdict, a twin ("= <name> (Arch)") that disagrees with its Arch row, and a
Brewfile line that is not one brew "<name>" or cask "<name>" from Homebrew's own
repositories (no tap, no options).

Verdicts: pass · pass-flag (Origin unclear, accepted by a ruling) · waiver
(signed exception; the until column is its re-check date) · swap (decided to go,
the note names the replacement) · pending (awaiting a ruling) · fail (must never
be installed).

Failures: a declared name with no row; an unknown verdict; a duplicate row; a
waiver without a date or past its date; a declared name whose verdict is fail.
Also a failure: a row whose name has a prefix other than manual:, or a manual:
name that is not lowercase letters, digits and . + -.
Warnings: each waiver whose date is 30 days away or less, with its date (from the
day after it, the waiver fails every check, and so every release); declared
names still marked swap or pending (failures with --rollout,
run before a machine is rebuilt), and rows whose name nothing declares (fail rows
and manual: rows excepted: the first exist to forbid, the second are declared by
no list).
Output lines start with FAIL, WARN or OK; bin/check.sh §15 runs this.

  --rollout     swap and pending (Arch names) are failures, not warnings
  --list        print every declared name with its source and verdict, then exit 0
  --today D     check as of the day D (YYYY-MM-DD) instead of today: which waivers
                lapse or are due by then (tests/register-waivers.sh)
  -h, --help    this text

needs:  Python 3 (standard library); the repo's package lists and packages/register.tsv
alone:  yes: start an empty register and point declared() at your own lists
here:   bin/check.sh §15 runs it on every check; CHECK_ROLLOUT=1 adds --rollout
exit:   0 no failures · 1 failures (listed) · 2 bad usage
see:    docs/security/software-supply/register.md, decisions/0013-software-rules-and-waivers.md,
        docs/records/handbook/07-packages.md
"""
# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

import datetime
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REGISTER = os.path.join(ROOT, "packages", "register.tsv")
VERDICTS = ("pass", "pass-flag", "waiver", "swap", "pending", "fail")
# a waiver warns this many days before its date, and fails from the day after it
DUE_DAYS = 30
NIX_WORDS = {"with", "pkgs", "lib", "optionals", "elem", "config", "dram", "roles", "in", "let", "inherit"}
# what no list declares: a lowercase name after the prefix (manual:battle.net)
MANUAL = "manual:"
MANUAL_NAME = re.compile(r"[a-z0-9][a-z0-9.+-]*")
# the Mac (docs/platforms/macos/README.md): one Homebrew formula or cask per Brewfile line,
# plus what the list stands on, the OS and the package manager that reads it
BREWFILE = os.path.join("packages", "brew", "Brewfile")
BREW_LINE = re.compile(r'(brew|cask) "([a-z0-9][a-z0-9@._+-]*)"')
MAC_PREFIXES = ("brew:", "cask:")
MAC_PLATFORM = ("macos", "homebrew")
TWIN = re.compile(r"= (\S+) \(Arch\)")


def usage(code):
    if code == 0:
        print(__doc__.strip())
    else:
        print(__doc__.splitlines()[0], file=sys.stderr)
    sys.exit(code)


def lines(path):
    with open(path, encoding="utf-8") as f:
        for line in f:
            s = line.strip()
            if s and not s.startswith("#"):
                yield s


def pacman_names(out):
    for sub in ("packages", os.path.join("packages", "roles")):
        d = os.path.join(ROOT, sub)
        for fn in sorted(os.listdir(d)):
            if fn.endswith(".txt"):
                for s in lines(os.path.join(d, fn)):
                    out.setdefault(s, os.path.join(sub, fn))


def dram_names(out):
    build_only = set(lines(os.path.join(ROOT, "pkgbuilds", "BUILD-ONLY")))
    for s in lines(os.path.join(ROOT, "pkgbuilds", "manifest.txt")):
        name = s.split("=")[0]
        if name not in build_only:
            out.setdefault(name, "pkgbuilds/manifest.txt")


def flatpak_names(out):
    d = os.path.join(ROOT, "packages", "flatpak")
    for fn in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if fn.endswith(".txt"):
            for app in lines(os.path.join(d, fn)):
                out.setdefault(app, os.path.join("packages", "flatpak", fn))


def user_tool_names(out):
    # per-user tools the re-lab role installs (re-lab-tools): uv tools and Ghidra extensions
    d = os.path.join(ROOT, "packages", "uv")
    for fn in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if fn.endswith(".txt"):
            for s in lines(os.path.join(d, fn)):
                out.setdefault(re.split(r"[=<>~!]", s)[0], os.path.join("packages", "uv", fn))
    for s in lines(os.path.join(ROOT, "packages", "ghidra-extensions.tsv")):
        out.setdefault(s.split("\t")[0], "packages/ghidra-extensions.tsv")


def nix_names(out):
    d = os.path.join(ROOT, "modules")
    for fn in sorted(os.listdir(d)):
        if not fn.endswith(".nix"):
            continue
        with open(os.path.join(d, fn), encoding="utf-8") as f:
            t = f.read()
        # ${pkgs.<name>} in strings (initExtra, ExecCondition, …) installs <name> too
        for p in re.findall(r"\$\{pkgs\.([A-Za-z0-9_+-]+)\}", t):
            out.setdefault(p, "modules/%s (${pkgs.%s})" % (fn, p))
        t = re.sub(r"#.*", "", t)
        t = re.sub(r'"[^"]*"', "", t)
        t = re.sub(r"with\s+[A-Za-z0-9_.]+\s*;", "", t)
        for m in re.finditer(r"home\.packages\s*=", t):
            stmt = t[m.end():t.index(";", m.end())]
            for block in re.findall(r"\[([^\]]*)\]", stmt):
                for tok in re.findall(r"[A-Za-z0-9_.+-]+", block):
                    tok = tok[5:] if tok.startswith("pkgs.") else tok
                    if tok not in NIX_WORDS:
                        out.setdefault(tok, "modules/" + fn)
        for p in re.findall(r"programs\.([A-Za-z0-9_-]+)", t):
            out.setdefault(p, "modules/%s (programs.%s)" % (fn, p))


def declared():
    out = {}
    pacman_names(out)
    dram_names(out)
    flatpak_names(out)
    user_tool_names(out)
    nix_names(out)
    return out


def is_manual(name):
    return name.startswith(MANUAL)


def is_mac(name):
    return name.startswith(MAC_PREFIXES) or name in MAC_PLATFORM


def brew_names(out, fails):
    # packages/brew/Brewfile, which `brew bundle` reads as Ruby: held here to one entry per
    # line, `brew "<formula>"` or `cask "<cask>"`, comments on lines of their own
    path = os.path.join(ROOT, BREWFILE)
    if not os.path.exists(path):
        return
    with open(path, encoding="utf-8") as f:
        for n, line in enumerate(f, 1):
            s = line.strip()
            if not s or s.startswith("#"):
                continue
            m = BREW_LINE.fullmatch(s)
            if not m:
                fails.append('%s:%d: %r is not one brew "<formula>" or cask "<cask>" from Homebrew\'s own '
                             "repositories (no tap, no options; own-line comments only)" % (BREWFILE, n, s))
                continue
            name = "%s:%s" % m.groups()
            if name in out:
                fails.append("%s:%d: %s is listed twice" % (BREWFILE, n, name))
            else:
                out[name] = BREWFILE
    for name in MAC_PLATFORM:
        out[name] = "%s (what it runs on)" % BREWFILE


def check_mac(rows, mnames, fails, warns):
    # the Mac's half: a row per name, the verdict rules, and twins that keep their Arch row's
    # verdict and date; returns the names by verdict and the number of twin rows
    missing = sorted(n for n in mnames if n not in rows)
    if missing:
        fails.append("%d Mac name(s) without a register row: %s" % (len(missing), " ".join(
            "%s (%s)" % (n, mnames[n]) for n in missing)))
    by = {v: [] for v in VERDICTS}
    for name in sorted(mnames):
        verdict = rows.get(name, (None,))[0]
        if verdict in by:
            by[verdict].append(name)
    if by["fail"]:
        fails.append("listed for the Mac but forbidden (verdict fail): %s" % " ".join(
            "%s (%s)" % (n, mnames[n]) for n in by["fail"]))
    for verdict, what in (("swap", "decided to go"),
                          ("pending", "awaiting a ruling (docs/security/software-supply/register.md)")):
        if by[verdict]:
            warns.append("%d Mac name(s) %s: %s" % (len(by[verdict]), what, " ".join(by[verdict])))
    twins = 0
    for name, (verdict, until, note, n) in sorted(rows.items()):
        m = TWIN.match(note) if is_mac(name) else None
        if not m:
            continue
        twins += 1
        arch = rows.get(m.group(1))
        if arch is None or is_mac(m.group(1)) or is_manual(m.group(1)):
            fails.append("register.tsv:%d: %s twins %s, which has no Arch row" % (n, name, m.group(1)))
        elif (verdict, until) != arch[:2]:
            fails.append("register.tsv:%d: %s is %s %s, but its Arch twin %s is %s %s (line %d): a twin keeps "
                         "the Arch verdict and date" % (n, name, verdict, until, m.group(1), arch[0], arch[1], arch[3]))
    unused = sorted(n for n, r in rows.items() if is_mac(n) and n not in mnames and r[0] != "fail")
    if unused:
        warns.append("%d Mac register row(s) name nothing in %s (drop them, or mark fail to forbid): %s" % (
            len(unused), BREWFILE, " ".join(unused)))
    return by, twins


def read_register(fails):
    rows = {}
    with open(REGISTER, encoding="utf-8") as f:
        for n, line in enumerate(f, 1):
            line = line.rstrip("\n")
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            cols = line.split("\t")
            if len(cols) != 4:
                fails.append("register.tsv:%d: want 4 tab-separated columns (name, verdict, until, note), got %d" % (n, len(cols)))
                continue
            name, verdict, until, note = (c.strip() for c in cols)
            if ":" in name and not (is_manual(name) and MANUAL_NAME.fullmatch(name[len(MANUAL):])) \
                    and not name.startswith(MAC_PREFIXES):
                fails.append("register.tsv:%d: %s: a name with a prefix is manual:<lowercase-name>, what "
                             "no list declares, or the Mac's brew:<formula> or cask:<cask>" % (n, name))
            if name in rows:
                fails.append("register.tsv:%d: duplicate row for %s" % (n, name))
            if verdict not in VERDICTS:
                fails.append("register.tsv:%d: %s has unknown verdict %r (one of %s)" % (n, name, verdict, ", ".join(VERDICTS)))
            if not note:
                fails.append("register.tsv:%d: %s has no note (say which rule and why)" % (n, name))
            rows[name] = (verdict, until, note, n)
    return rows


def due_soon(waivers, today):
    # one line for the waivers whose date is DUE_DAYS away or less, grouped by date
    dates = sorted({due for due, _ in waivers})
    parts = []
    for d in dates:
        left = (d - today).days
        when = "today" if left == 0 else "in 1 day" if left == 1 else "in %d days" % left
        parts.append("%s (%s): %s" % (d.isoformat(), when, " ".join(sorted(n for due, n in waivers if due == d))))
    return ("%d waiver(s) fall due within %d days — %s. Each fails every check, and so every release, from "
            "the day after its date: re-check it (decisions/0013) and move its date or the package" % (
                len(waivers), DUE_DAYS, "; ".join(parts)))


def main():
    rollout = listing = False
    today = datetime.date.today()
    args = sys.argv[1:]
    while args:
        a = args.pop(0)
        if a in ("-h", "--help"):
            usage(0)
        elif a == "--rollout":
            rollout = True
        elif a == "--list":
            listing = True
        elif a == "--today" and args:
            try:
                today = datetime.date.fromisoformat(args.pop(0))
            except ValueError:
                usage(2)
        else:
            usage(2)
    fails, warns = [], []
    if not os.path.exists(REGISTER):
        print("FAIL packages/register.tsv does not exist")
        sys.exit(1)
    rows = read_register(fails)
    names = declared()
    mfails, mwarns = [], []  # the Mac's (packages/brew/Brewfile)
    mnames = {}
    brew_names(mnames, mfails)
    if listing:
        for name, src in sorted(names.items()):
            print("%-34s %-10s %s" % (name, rows.get(name, ("-",))[0], src))
        for name, src in sorted(mnames.items()):
            print("%-34s %-10s %s" % (name, rows.get(name, ("-",))[0], src))
        for name in sorted(n for n in rows if is_manual(n)):
            print("%-34s %-10s %s" % (name, rows[name][0], "by hand (no list declares it)"))
        sys.exit(0)
    missing = sorted(n for n in names if n not in rows)
    if missing:
        fails.append("%d declared name(s) without a register row: %s" % (len(missing), " ".join(
            "%s (%s)" % (n, names[n]) for n in missing)))
    by = {v: [] for v in VERDICTS}
    for name in sorted(names):
        verdict = rows.get(name, (None,))[0]
        if verdict in by:
            by[verdict].append(name)
    soon, msoon = [], []  # (date, name) of the waivers due within DUE_DAYS
    for name, (verdict, until, note, n) in sorted(rows.items()):
        if verdict == "waiver":
            try:
                due = datetime.date.fromisoformat(until)
            except ValueError:
                fails.append("register.tsv:%d: waiver %s needs a re-check date YYYY-MM-DD in the until column" % (n, name))
                continue
            if due < today:
                (mfails if is_mac(name) else fails).append("waiver for %s expired %s — re-check it (decisions/0013) and move the date or the package" % (name, until))
            elif (due - today).days <= DUE_DAYS:
                (msoon if is_mac(name) else soon).append((due, name))
    if soon:
        warns.append(due_soon(soon, today))
    if msoon:
        mwarns.append("Mac: " + due_soon(msoon, today))
    if by["fail"]:
        fails.append("declared but forbidden (verdict fail): %s" % " ".join(
            "%s (%s)" % (n, names[n]) for n in by["fail"]))
    for verdict, what in (("swap", "decided to go"),
                          ("pending", "awaiting an Origin ruling (docs/security/software-supply/register.md)")):
        if by[verdict]:
            msg = "%d declared name(s) %s: %s" % (len(by[verdict]), what, " ".join(by[verdict]))
            (fails if rollout else warns).append(msg)
    unused = sorted(n for n, r in rows.items() if n not in names and r[0] != "fail" and not is_manual(n)
                    and not is_mac(n))
    if unused:
        warns.append("%d register row(s) name nothing declared (drop them, or mark fail to forbid): %s" % (
            len(unused), " ".join(unused)))
    mby, mtwins = check_mac(rows, mnames, mfails, mwarns)
    for m in fails + mfails:
        print("FAIL " + m)
    for m in warns + mwarns:
        print("WARN " + m)
    if not fails:
        counts = ", ".join("%d %s" % (len(by[v]), v) for v in VERDICTS if by[v])
        manual = sorted(n for n in rows if is_manual(n))
        print("OK %d declared names all have a verdict (%s); %d waiver(s) in date; %d manual: row(s), %d of "
              "them fail" % (len(names), counts, sum(1 for n, r in rows.items() if r[0] == "waiver" and not is_mac(n)), len(manual),
                             sum(1 for n in manual if rows[n][0] == "fail")))
    if mnames and not mfails:
        counts = ", ".join("%d %s" % (len(mby[v]), v) for v in VERDICTS if mby[v])
        print("OK %d Mac names (%s) all have a verdict (%s); %d waiver(s) in date; %d twin row(s) agree "
              "with Arch" % (len(mnames), BREWFILE, counts,
                             sum(1 for n, r in rows.items() if r[0] == "waiver" and is_mac(n)), mtwins))
    sys.exit(1 if fails or mfails else 0)


if __name__ == "__main__":
    main()
