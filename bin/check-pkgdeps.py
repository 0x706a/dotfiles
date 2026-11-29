#!/usr/bin/env python3
"""usage: check-pkgdeps.py [--db-dir DIR | --refresh | --mirror URL] [--pkgbuilds DIR]
       check-pkgdeps.py --stubs DIR [--pkgbuilds DIR]

Checks that the [dram] recipes still fit Arch's repos. Every depends, makedepends
and checkdepends of every pkgbuilds/*/.SRCINFO, with their _x86_64 forms, must be
met by a package of core, extra or multilib, or by a [dram] recipe or one of its
provides; a versioned conflicts must match none of them. Versions follow alpm:
[epoch:]pkgver[-pkgrel] compared segment by segment as vercmp does, a constraint
without -pkgrel ignores the pkgrel, and only a provides with =version meets a
versioned constraint. When Arch moves past a pin (hyprland=0.56.2 once [extra]
had 0.57.0), `pacman -Syu` refuses on every host; this sees it the day the repos
change. A Hyprland plugin's pkgver is the Hyprland it was built for; once the
repos carry another, the plugin is skipped at login until it is rebuilt, so that
fails too. Prints one "ok: ..." line, or a line per broken constraint:
  FAIL <recipe>: <field> <constraint>: the repos have <version> (<repo>)
  FAIL <recipe>: built for hyprland <ver>: the repos have <version> (<repo>); rebuild it
The databases are downloaded as bin/check-pkgnames.py does it, into
~/.cache/dram/pkgdb/ (re-used for 24 h), or read from a directory. --stubs
writes a stand-in [dram] for pacman to resolve against instead.

  --db-dir DIR      read DIR/core.db, DIR/extra.db and DIR/multilib.db; download
                    nothing (an Arch Linux Archive day, a test's fixtures)
  --refresh         download the databases even if the cached copies are fresh
  --mirror URL      mirror base (default https://geo.mirror.pkgbuild.com); never
                    archlinux.org, which this LAN cannot reach
  --pkgbuilds DIR   the recipes to read (default this repo's pkgbuilds/), such as
                    an older tree unpacked with git archive
  --stubs DIR       check nothing: write DIR/<pkgname>/PKGBUILD for each [dram]
                    package, with its name, version, arch, depends, provides,
                    conflicts and replaces and no files, for makepkg to build a
                    stand-in repo from (tests/host-packages-container.sh); DIR must
                    be empty or absent
  -h, --help        this text

needs:  python3; network access to an Arch mirror unless --db-dir; bin/check-pkgnames.py
alone:  yes, for any directory of .SRCINFO files, with bin/check-pkgnames.py beside it
here:   bin/check.sh §12 when CHECK_PKGDB=1; tests/pkgdeps-offline.py (T0); daily in
        .github/workflows/canary.yml, which also runs --stubs
exit:   0 every constraint holds, or the stubs are written · 1 a constraint is broken,
        a database cannot be read, or DIR is not empty · 2 bad usage
see:    docs/toolchain/packaging/README.md, docs/operations/quality/README.md
"""
# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

import importlib.util
import os
import shlex
import sys
import tarfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NEEDS = ("depends", "makedepends", "checkdepends")  # each must be met
ARCH = "x86_64"  # the hosts' architecture: depends_x86_64 and the like count too
DIGITS = "0123456789"
LETTERS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
OPS = (">=", "<=", "=", "<", ">")  # alpm looks for them in this order
SHOWN = 3  # offers listed in a FAIL line


def usage(code):
    if code == 0:
        print(__doc__.strip())
    else:
        print(__doc__.splitlines()[0], file=sys.stderr)
    sys.exit(code)


def parse_args(argv):
    opts = {"db_dir": None, "refresh": False, "mirror": None, "stubs": None,
            "pkgbuilds": os.path.join(ROOT, "pkgbuilds")}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ("-h", "--help"):
            usage(0)
        elif a == "--refresh":
            opts["refresh"] = True
        elif a in ("--db-dir", "--mirror", "--pkgbuilds", "--stubs") and i + 1 < len(argv):
            opts[a[2:].replace("-", "_")] = argv[i + 1]
            i += 1
        else:
            usage(2)
        i += 1
    if opts["db_dir"] and (opts["refresh"] or opts["mirror"]):
        usage(2)  # a directory is read as it is: nothing to refresh, no mirror
    if opts["stubs"] and (opts["db_dir"] or opts["refresh"] or opts["mirror"]):
        usage(2)  # the stubs read no database
    opts["mirror"] = (opts["mirror"] or "https://geo.mirror.pkgbuild.com").rstrip("/")
    return opts


def pkgnames():
    """bin/check-pkgnames.py as a module: its download and its reader of the databases."""
    sys.dont_write_bytecode = True  # the load leaves no bin/__pycache__/ behind
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "check-pkgnames.py")
    spec = importlib.util.spec_from_file_location("check_pkgnames", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


# --- alpm's version rules (lib/libalpm/version.c, deps.c) -----------------------------
def rpmvercmp(a, b):
    """-1, 0 or 1 as a is older, the same or newer: runs of ASCII digits and of letters
    compare in turn, anything else separates them, and a numeric run beats a letter one."""
    if a == b:
        return 0
    la, lb = len(a), len(b)
    i = j = 0  # the start of the next run in a and b
    pi = pj = 0  # the end of the last run
    while i < la and j < lb:
        while i < la and a[i] not in DIGITS and a[i] not in LETTERS:
            i += 1
        while j < lb and b[j] not in DIGITS and b[j] not in LETTERS:
            j += 1
        if i >= la or j >= lb:
            break
        if i - pi != j - pj:  # separators of different lengths
            return -1 if i - pi < j - pj else 1
        pi, pj = i, j
        isnum = a[i] in DIGITS
        kind = DIGITS if isnum else LETTERS
        while pi < la and a[pi] in kind:
            pi += 1
        while pj < lb and b[pj] in kind:
            pj += 1
        one, two = a[i:pi], b[j:pj]
        if not two:  # b has a run of the other kind here
            return 1 if isnum else -1
        if isnum:
            one, two = one.lstrip("0"), two.lstrip("0")
            if len(one) != len(two):
                return 1 if len(one) > len(two) else -1
        if one != two:
            return 1 if one > two else -1
        i, j = pi, pj
    if i >= la and j >= lb:
        return 0
    # what is left decides: an empty rest loses to anything but letters, letters lose
    if (i >= la and b[j] not in LETTERS) or (i < la and a[i] in LETTERS):
        return -1
    return 1


def evr(v):
    """(epoch, version, release) as alpm's parseEVR splits [epoch:]version[-release];
    epoch "0" when there is none, release None when there is no dash."""
    s = 0
    while s < len(v) and v[s] in DIGITS:
        s += 1
    dash = v.rfind("-", s)
    if s < len(v) and v[s] == ":":
        epoch, start = v[:s] or "0", s + 1
    else:
        epoch, start = "0", 0
    if dash >= 0:
        return epoch, v[start:dash], v[dash + 1 :]
    return epoch, v[start:], None


def vercmp(a, b):
    """alpm_pkg_vercmp: the release counts only when both versions have one."""
    if a == b:
        return 0
    e1, v1, r1 = evr(a)
    e2, v2, r2 = evr(b)
    c = rpmvercmp(e1, e2) or rpmvercmp(v1, v2)
    if c == 0 and r1 is not None and r2 is not None:
        c = rpmvercmp(r1, r2)
    return c


def parse_dep(s):
    """(name, op, version) of a constraint such as hyprland=0.56.2; op and version None
    for a bare name; an optdepends-style ": description" is dropped."""
    s = s.split(": ", 1)[0]
    for op in OPS:
        k = s.find(op)
        if k >= 0:
            return s[:k], op, s[k + len(op) :]
    return s, None, None


def holds(have, op, want):
    c = vercmp(have, want)
    return {"=": c == 0, ">=": c >= 0, "<=": c <= 0, ">": c > 0, "<": c < 0}[op]


# --- the offers: every name a package or a provides puts on the table ----------------
def add_offer(offers, name, version, where, pkg):
    """version None: a provides without =version, which meets only a bare name."""
    offers.setdefault(name, []).append((version, where, pkg))


def add_package(offers, name, version, provides, where):
    add_offer(offers, name, version, where, name)
    for p in provides:
        pn, op, pv = parse_dep(p)
        add_offer(offers, pn, pv if op == "=" else None, "%s, provided by %s" % (where, name), name)


def meets(offer, op, want):
    version = offer[0]
    if op is None:
        return True
    return version is not None and holds(version, op, want)


def shown(offer):
    version, where, _ = offer
    return "%s (%s)" % (version if version is not None else "no version", where)


def listed(cands):
    more = ", ..." if len(cands) > SHOWN else ""
    return ", ".join(shown(o) for o in cands[:SHOWN]) + more


# --- the recipes ------------------------------------------------------------------------
def read_srcinfo(path):
    """(base, packages) of a .SRCINFO: base maps each key of the pkgbase section to its
    values, packages is [(pkgname, keys that section sets)], each set key overriding the
    base's (an empty value clears it)."""
    base, packages, section = {}, [], None
    with open(path, encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            key, sep, value = line.partition(" = ")
            if not sep and line.endswith(" ="):
                key, value = line[:-2], ""
            elif not sep:
                continue
            if key == "pkgbase":
                section = base
            elif key == "pkgname":
                section = {}
                packages.append((value, section))
            elif section is not None:
                section.setdefault(key, []).append(value)
    return base, packages


def effective(base, pkg, key):
    values = pkg[key] if key in pkg else base.get(key, [])
    return [v for v in values if v]


def read_recipes(pkgbuilds):
    """[(recipe, version, [(pkgname, {key: values})])] for each pkgbuilds/<recipe>/.SRCINFO."""
    recipes = []
    for d in sorted(os.listdir(pkgbuilds)):
        path = os.path.join(pkgbuilds, d, ".SRCINFO")
        if not os.path.isfile(path):
            continue
        base, packages = read_srcinfo(path)
        epoch = (base.get("epoch") or [""])[0]
        version = "%s%s-%s" % (epoch + ":" if epoch not in ("", "0") else "",
                               (base.get("pkgver") or [""])[0], (base.get("pkgrel") or [""])[0])
        keys = NEEDS + ("conflicts", "provides", "replaces")
        pkgs = []
        for name, section in packages:
            got = {k: effective(base, section, k) + effective(base, section, k + "_" + ARCH) for k in keys}
            got["arch"] = effective(base, section, "arch")
            pkgs.append((name, got))
        recipes.append((d, version, pkgs))
    return recipes


def check(recipes, offers):
    """(failures, constraints checked): each failure a FAIL line."""
    fails, n = [], 0
    for recipe, _, pkgs in recipes:
        seen = set()
        for pkgname, keys in pkgs:
            for field in NEEDS + ("conflicts",):
                for c in keys[field]:
                    if (field, c) in seen:
                        continue
                    seen.add((field, c))
                    name, op, want = parse_dep(c)
                    if field == "conflicts":
                        if op is None:
                            continue  # a bare conflict names what may not be installed beside it
                        n += 1
                        hits = [o for o in offers.get(name, []) if o[2] != pkgname and meets(o, op, want)]
                        if hits:
                            fails.append("FAIL %s: conflicts %s: the repos have %s" % (recipe, c, listed(hits)))
                        continue
                    n += 1
                    cands = offers.get(name, [])
                    if not cands:
                        fails.append("FAIL %s: %s %s: the repos have no %s" % (recipe, field, c, name))
                    elif not any(meets(o, op, want) for o in cands):
                        fails.append("FAIL %s: %s %s: the repos have %s" % (recipe, field, c, listed(cands)))
    fails += built_for(recipes, offers)
    return fails, n


# A Hyprland plugin runs only on the Hyprland it was compiled against, and its package no
# longer pins it: the plugin's pkgver is that Hyprland's, and hyprland.lua skips a plugin
# whose build stamp does not match the running compositor. So a newer hyprland in the repos
# breaks no upgrade but turns the plugin off at the next login until it is rebuilt.
TRACKS = ("hyprland-plugin-", "hyprland")


def built_for(recipes, offers):
    """A FAIL line for each plugin recipe built for another hyprland than the repos carry."""
    prefix, target = TRACKS
    repo = [o for o in offers.get(target, []) if o[0] is not None and o[1] != "[dram]" and "provided by" not in o[1]]
    if not repo:
        return []
    have = evr(repo[0][0])[1]
    fails = []
    for recipe, version, _ in recipes:
        if recipe.startswith(prefix):
            mine = evr(version)[1]
            if mine != have:
                fails.append("FAIL %s: built for %s %s: the repos have %s (%s); rebuild it "
                             "(docs/toolchain/packaging/README.md §9)" % (recipe, target, mine, repo[0][0], repo[0][1]))
    return fails


def write_stubs(recipes, out):
    """One PKGBUILD per [dram] package with no files: what a repo database records of it
    (name, version, arch, depends, provides, conflicts, replaces) and nothing else."""
    if os.path.isdir(out) and os.listdir(out):
        print("error: %s is not empty" % out, file=sys.stderr)
        sys.exit(1)
    n = 0
    for recipe, version, pkgs in recipes:
        epoch, ver, rel = evr(version)
        for name, keys in pkgs:
            arch = keys["arch"] or ["any"]
            if "any" not in arch and ARCH not in arch:
                continue  # never in the x86_64 repo
            lines = ["# a stand-in for the [dram] package %s (pkgbuilds/%s): metadata, no files" % (name, recipe),
                     "pkgname=%s" % shlex.quote(name), "pkgver=%s" % shlex.quote(ver),
                     "pkgrel=%s" % shlex.quote(rel or "1")]
            if epoch != "0":
                lines.append("epoch=%s" % shlex.quote(epoch))
            lines.append("pkgdesc=%s" % shlex.quote("stand-in for the [dram] package " + name))
            for key in ("arch", "depends", "provides", "conflicts", "replaces"):
                values = arch if key == "arch" else keys[key]
                lines.append("%s=(%s)" % (key, " ".join(shlex.quote(v) for v in values)))
            lines += ["options=('!strip' '!debug')", "package() {", "  :", "}"]
            os.makedirs(os.path.join(out, name))
            with open(os.path.join(out, name, "PKGBUILD"), "w", encoding="utf-8") as f:
                f.write("\n".join(lines) + "\n")
            n += 1
    print("wrote %d stand-in PKGBUILDs under %s" % (n, out))


def main():
    opts = parse_args(sys.argv[1:])
    pn = pkgnames()
    if not os.path.isdir(opts["pkgbuilds"]):
        print("error: %s is not a directory" % opts["pkgbuilds"], file=sys.stderr)
        sys.exit(1)
    recipes = read_recipes(opts["pkgbuilds"])
    if not recipes:
        print("error: no */.SRCINFO under %s" % opts["pkgbuilds"], file=sys.stderr)
        sys.exit(1)
    if opts["stubs"]:
        write_stubs(recipes, opts["stubs"])
        return
    offers = {}
    try:
        if opts["db_dir"]:
            paths = [os.path.join(opts["db_dir"], r + ".db") for r in pn.REPOS]
            missing = [p for p in paths if not os.path.isfile(p)]
            if missing:
                print("error: no %s" % ", ".join(missing), file=sys.stderr)
                sys.exit(1)
        else:
            if pn.unreachable(opts["mirror"]):
                print("error: archlinux.org is unreachable from this LAN; use a mirror", file=sys.stderr)
                sys.exit(2)
            os.makedirs(pn.CACHE, exist_ok=True)
            paths = [pn.fetch(opts["mirror"], r, pn.CACHE, opts["refresh"]) for r in pn.REPOS]
        for repo, path in zip(pn.REPOS, paths):
            for pkg in pn.packages(path):
                for name in pkg.get("%NAME%", ())[:1]:
                    add_package(offers, name, (pkg.get("%VERSION%") or [""])[0], pkg.get("%PROVIDES%", ()), repo)
    except (OSError, tarfile.TarError) as e:
        where = opts["db_dir"] or opts["mirror"]
        print("error: could not read the sync databases from %s: %s" % (where, e), file=sys.stderr)
        sys.exit(1)
    for recipe, version, pkgs in recipes:
        for name, keys in pkgs:
            add_package(offers, name, version, keys["provides"], "[dram]")
    fails, n = check(recipes, offers)
    if fails:
        print("\n".join(fails))
        sys.exit(1)
    print("ok: %d constraints of %d [dram] recipes hold in %s and [dram]" % (n, len(recipes), "/".join(pn.REPOS)))


if __name__ == "__main__":
    main()
