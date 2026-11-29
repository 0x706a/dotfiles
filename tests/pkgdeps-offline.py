#!/usr/bin/env python3
"""usage: pkgdeps-offline.py

Test tier T0 for bin/check-pkgdeps.py, with no network: its version comparison
against pacman's own vercmp cases (test/util/vercmptest.sh), each both ways, and
against pacman's vercmp itself where it is installed (an Arch host); the
constraint and version parsers; this repo's .SRCINFO files read back at the
versions pkgbuilds/manifest.txt records; then the program itself on recipes and
sync databases built in a temp directory: the Hyprland pin of 2026-10 passing
against the 10-28 repos and failing against 10-29, a pkgrel that counts only when
the constraint names one, epochs, [dram] recipes and their provides as providers
(an unversioned provides meets only a bare name), sonames, multilib, a split
package's overrides, versioned conflicts, names no repo has, and bad usage; and
--stubs, whose PKGBUILDs bash reads back as each package's metadata.
bin/check.sh runs it (section 12) as `python3 -I tests/pkgdeps-offline.py`.

exit: 0 every check passed · 1 a check failed
see: tests/README.md, bin/check-pkgdeps.py
"""
# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT
import importlib.util
import io
import os
import subprocess
import sys
import tarfile
import tempfile

if len(sys.argv) > 1:
    print(__doc__.strip())
    sys.exit(0 if sys.argv[1] in ("-h", "--help") else 2)

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROG = os.path.join(REPO, "bin", "check-pkgdeps.py")
sys.dont_write_bytecode = True  # no bin/__pycache__/ behind
spec = importlib.util.spec_from_file_location("check_pkgdeps", PROG)
pd = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pd)
fails = total = 0


def check(name, cond, got=""):
    global fails, total
    total += 1
    print(("ok   " if cond else "FAIL ") + name)
    if not cond:
        fails += 1
        print("     got: %s" % (got,))


# --- vercmp: pacman's test/util/vercmptest.sh, each case both ways ---------------------
VERCMP = [
    ("1.5.0", "1.5.0", 0), ("1.5.1", "1.5.0", 1),  # same length, no pkgrel
    ("1.5.1", "1.5", 1),  # mixed length
    ("1.5.0-1", "1.5.0-1", 0), ("1.5.0-1", "1.5.0-2", -1), ("1.5.0-1", "1.5.1-1", -1),
    ("1.5.0-2", "1.5.1-1", -1),  # with pkgrel
    ("1.5-1", "1.5.1-1", -1), ("1.5-2", "1.5.1-1", -1), ("1.5-2", "1.5.1-2", -1),
    ("1.5", "1.5-1", 0), ("1.5-1", "1.5", 0), ("1.1-1", "1.1", 0), ("1.0-1", "1.1", -1),
    ("1.1-1", "1.0", 1),  # a pkgrel on one side only does not count
    ("1.5b-1", "1.5-1", -1), ("1.5b", "1.5", -1), ("1.5b-1", "1.5", -1), ("1.5b", "1.5.1", -1),
    ("1.0a", "1.0alpha", -1), ("1.0alpha", "1.0b", -1), ("1.0b", "1.0beta", -1),
    ("1.0beta", "1.0rc", -1), ("1.0rc", "1.0", -1),  # vercmp(8)'s own order
    ("1.5.a", "1.5", 1), ("1.5.b", "1.5.a", 1), ("1.5.1", "1.5.b", 1),  # dotted letters
    ("1.5.b-1", "1.5.b", 0), ("1.5-1", "1.5.b", -1),
    ("2.0", "2_0", 0), ("2.0_a", "2_0.a", 0), ("2.0a", "2.0.a", -1), ("2___a", "2_a", 1),
    ("0:1.0", "0:1.0", 0), ("0:1.0", "0:1.1", -1), ("1:1.0", "0:1.0", 1), ("1:1.0", "0:1.1", 1),
    ("1:1.0", "2:1.1", -1),  # epochs
    ("1:1.0", "0:1.0-1", 1), ("1:1.0-1", "0:1.1-1", 1),
    ("0:1.0", "1.0", 0), ("0:1.0", "1.1", -1), ("0:1.1", "1.0", 1), ("1:1.0", "1.0", 1),
    ("1:1.0", "1.1", 1), ("1:1.1", "1.1", 1),
    # this repo's own shapes: a subrelease, a pin without pkgrel, git and letter versions
    ("0.57.2-1.1", "0.57.2-1", 1), ("0.57.2-1.1", "0.57.2", 0), ("0.57.0-1", "0.56.2", 1),
    ("r23.82c45fc-1", "r23.82c45fc-1", 0), ("A75-1", "A74-1", 1), ("2.28-4", "2.28", 0),
    ("1.010", "1.10", 0), ("1.0010", "1.9", 1),
]
bad = []
for a, b, want in VERCMP:
    for x, y, w in ((a, b, want), (b, a, -want)):
        got = pd.vercmp(x, y)
        if got != w:
            bad.append("vercmp(%s, %s) = %d, want %d" % (x, y, got, w))
check("vercmp: %d cases, both ways" % len(VERCMP), not bad, "; ".join(bad))
# on an Arch host or in the canary's container, pacman's own vercmp answers the same
VERCMP_BIN = next((os.path.join(d, "vercmp") for d in os.environ.get("PATH", "").split(os.pathsep)
                   if os.access(os.path.join(d, "vercmp"), os.X_OK)), None)
if VERCMP_BIN:
    bad = []
    for a, b, want in VERCMP:
        got = subprocess.run([VERCMP_BIN, a, b], capture_output=True, text=True).stdout.strip()
        if got != str(want):
            bad.append("%s %s: vercmp says %s, want %d" % (a, b, got, want))
    check("pacman's %s agrees on every case" % VERCMP_BIN, not bad, "; ".join(bad))

DEPS = [
    ("hyprland=0.56.2", ("hyprland", "=", "0.56.2")), ("glibc>=2.28-4", ("glibc", ">=", "2.28-4")),
    ("foo<=1:2", ("foo", "<=", "1:2")), ("foo<2", ("foo", "<", "2")), ("foo>2", ("foo", ">", "2")),
    ("libfoo.so=1-64", ("libfoo.so", "=", "1-64")), ("git", ("git", None, None)),
    ("steam: the client Big Picture runs", ("steam", None, None)),
]
bad = ["%s -> %s" % (s, pd.parse_dep(s)) for s, want in DEPS if pd.parse_dep(s) != want]
check("parse_dep: %d constraints" % len(DEPS), not bad, "; ".join(bad))
EVR = [("1:2.0-3", ("1", "2.0", "3")), ("2.0", ("0", "2.0", None)), ("0.57.2-1.1", ("0", "0.57.2", "1.1")),
       (":1.0-1", ("0", "1.0", "1")), ("r23.82c45fc-1", ("0", "r23.82c45fc", "1"))]
bad = ["%s -> %s" % (s, pd.evr(s)) for s, want in EVR if pd.evr(s) != want]
check("evr: %d versions split as parseEVR does" % len(EVR), not bad, "; ".join(bad))

# --- this repo's recipes read back at the manifest's versions ------------------------
manifest = {}
with open(os.path.join(REPO, "pkgbuilds", "manifest.txt"), encoding="utf-8") as f:
    for line in f:
        s = line.strip()
        if s and not s.startswith("#"):
            name, _, version = s.partition("=")
            manifest[name] = version
read = {name: version for _, version, pkgs in pd.read_recipes(os.path.join(REPO, "pkgbuilds")) for name, _ in pkgs}
check("pkgbuilds/: %d packages read, each at its manifest.txt version" % len(manifest), read == manifest,
      sorted(set(read.items()) ^ set(manifest.items())))


# --- the program against fixtures -----------------------------------------------------
def write_db(path, pkgs):
    """A sync database: a gzip tar of <name>-<version>/desc; pkgs is [(name, version, provides)]."""
    with tarfile.open(path, "w:gz") as tar:
        for name, version, provides in pkgs:
            text = "%%NAME%%\n%s\n\n%%VERSION%%\n%s\n\n" % (name, version)
            if provides:
                text += "%PROVIDES%\n" + "\n".join(provides) + "\n\n"
            d = tarfile.TarInfo("%s-%s" % (name, version))
            d.type, d.mode = tarfile.DIRTYPE, 0o755
            tar.addfile(d)
            data = text.encode()
            m = tarfile.TarInfo("%s-%s/desc" % (name, version))
            m.size, m.mode = len(data), 0o644
            tar.addfile(m, io.BytesIO(data))


def write_repos(d, core=(), extra=(), multilib=()):
    os.makedirs(d)
    for repo, pkgs in (("core", core), ("extra", extra), ("multilib", multilib)):
        write_db(os.path.join(d, repo + ".db"), pkgs)
    return d


def srcinfo(name, ver, rel, lines=(), packages=None):
    """A .SRCINFO: the pkgbase section with lines ("key = value"), then each package
    section: packages is [(pkgname, lines)], default one package named as the base."""
    out = ["pkgbase = %s" % name, "\tpkgver = %s" % ver, "\tpkgrel = %s" % rel, "\tarch = x86_64"]
    out += ["\t" + s for s in lines]
    for pkgname, plines in packages or [(name, ())]:
        out += ["", "pkgname = %s" % pkgname] + ["\t" + s for s in plines]
    return "\n".join(out) + "\n"


def write_recipes(d, recipes):
    for name, text in recipes.items():
        os.makedirs(os.path.join(d, name))
        with open(os.path.join(d, name, ".SRCINFO"), "w", encoding="utf-8") as f:
            f.write(text)
    return d


def run(*args):
    env = dict(os.environ, HOME=TMP)  # a download, should one happen, stays in the temp dir
    r = subprocess.run([sys.executable, "-I", PROG] + list(args), capture_output=True, text=True,
                       env=env, timeout=60)
    return r.returncode, r.stdout.strip(), r.stderr.strip()


with tempfile.TemporaryDirectory() as TMP:
    # the incident: the plugins' pin against the repos of 2026-10-28 and 2026-10-29
    pins = write_recipes(os.path.join(TMP, "pins"), {
        "hyprland-plugin-hyprfocus": srcinfo("hyprland-plugin-hyprfocus", "0.56.2", "3.1", [
            "makedepends = git", "makedepends = hyprland", "depends = hyprland=0.56.2"]),
    })
    day1 = write_repos(os.path.join(TMP, "2026-10-28"), core=[("git", "2.51.0-1", [])],
                       extra=[("hyprland", "0.56.2-4", [])])
    day2 = write_repos(os.path.join(TMP, "2026-10-29"), core=[("git", "2.51.0-1", [])],
                       extra=[("hyprland", "0.57.0-1", [])])
    rc, out, err = run("--db-dir", day1, "--pkgbuilds", pins)
    check("the pin hyprland=0.56.2 holds against hyprland 0.56.2-4 (no pkgrel in the pin)",
          rc == 0 and out == "ok: 3 constraints of 1 [dram] recipes hold in core/extra/multilib and [dram]",
          (rc, out, err))
    rc, out, err = run("--db-dir", day2, "--pkgbuilds", pins)
    check("the pin fails once [extra] has hyprland 0.57.0-1, exit 1, and the plugin is out of date",
          rc == 1 and out.splitlines() == [
              "FAIL hyprland-plugin-hyprfocus: depends hyprland=0.56.2: the repos have 0.57.0-1 (extra)",
              "FAIL hyprland-plugin-hyprfocus: built for hyprland 0.56.2: the repos have 0.57.0-1 (extra); "
              "rebuild it (docs/toolchain/packaging/README.md §9)"],
          (rc, out, err))
    # unpinned (depends = hyprland): nothing blocks pacman, but a plugin built for another
    # hyprland is skipped at login, so the canary asks for a rebuild
    unpinned = write_recipes(os.path.join(TMP, "unpinned"), {
        "hyprland-plugin-hyprfocus": srcinfo("hyprland-plugin-hyprfocus", "0.56.2", "4", [
            "makedepends = git", "makedepends = hyprland", "depends = hyprland"]),
    })
    rc, out, err = run("--db-dir", day2, "--pkgbuilds", unpinned)
    check("an unpinned plugin built for 0.56.2 asks for a rebuild once [extra] has 0.57.0-1",
          rc == 1 and out == "FAIL hyprland-plugin-hyprfocus: built for hyprland 0.56.2: the repos have 0.57.0-1 (extra); "
          "rebuild it (docs/toolchain/packaging/README.md §9)", (rc, out, err))
    rc, out, err = run("--db-dir", day1, "--pkgbuilds", unpinned)
    check("an unpinned plugin built for 0.56.2 passes while [extra] has 0.56.2-4", rc == 0, (rc, out, err))

    # the rules, one recipe each
    rules = write_recipes(os.path.join(TMP, "rules"), {
        "relpin": srcinfo("relpin", "1", "1", ["depends = foo=1.0-2"]),
        "relok": srcinfo("relok", "1", "1", ["depends = foo=1.0", "depends = foo>=1.0-3", "depends = foo<1.1"]),
        "epochs": srcinfo("epochs", "1", "1", ["depends = bar>=1:2.0", "depends = baz>=2.0"]),
        "provider": srcinfo("provider", "1", "1", [
            "depends = viaprov", "provides = libthing=2.1", "provides = libother", "provides = libge>=3"]),
        "viaprov": srcinfo("viaprov", "1", "1", [
            "depends = libthing>=2", "depends = libother>=1", "depends = libother", "depends = libge>=3"]),
        "missing": srcinfo("missing", "1", "1", [
            "depends = nosuch", "checkdepends = gone-too", "depends_x86_64 = nosuch64",
            "depends_aarch64 = only-on-arm", "optdepends = nosuch-opt: not checked"]),
        "sonames": srcinfo("sonames", "1", "1", ["depends = libfoo.so=1-64", "makedepends = lib32-glibc>=2.40"]),
        "conflicting": srcinfo("conflicting", "1", "1", [
            "conflicts = qux>=3", "conflicts = quux<2", "conflicts = code", "conflicts = conflicting<2"]),
        "split": srcinfo("split", "1", "1", ["depends = gone-dep"], [
            ("split-a", ["depends = foo"]), ("split-b", ["depends ="])]),
        "subrel": srcinfo("subrel", "1.0", "1.1", ["depends = split-a", "depends = split-b"]),
        "needsubrel": srcinfo("needsubrel", "1", "1", ["depends = subrel=1.0-1.1", "depends = subrel>1.0-1"]),
    })
    repos = write_repos(
        os.path.join(TMP, "rules-db"),
        core=[("foo", "1.0-3", []), ("foolib", "3.0-1", ["libfoo.so=1-64"])],
        extra=[("bar", "2.5-1", []), ("baz", "1:1.0-1", []), ("qux", "3.1-1", []), ("quux", "2.0-1", []),
               ("code", "1.100-1", [])],
        multilib=[("lib32-glibc", "2.42+r1-1", [])])
    rc, out, err = run("--db-dir", repos, "--pkgbuilds", rules)
    want = {
        "FAIL conflicting: conflicts qux>=3: the repos have 3.1-1 (extra)",
        "FAIL epochs: depends bar>=1:2.0: the repos have 2.5-1 (extra)",
        "FAIL missing: depends nosuch: the repos have no nosuch",
        "FAIL missing: depends nosuch64: the repos have no nosuch64",
        "FAIL missing: checkdepends gone-too: the repos have no gone-too",
        "FAIL relpin: depends foo=1.0-2: the repos have 1.0-3 (core)",
        "FAIL viaprov: depends libother>=1: the repos have no version ([dram], provided by provider)",
        "FAIL viaprov: depends libge>=3: the repos have no version ([dram], provided by provider)",
    }
    lines = set(out.splitlines())
    check("exit 1 when a constraint breaks", rc == 1, (rc, err))
    check("each broken constraint has its line, and only those", lines == want,
          "missing %s; extra %s" % (sorted(want - lines), sorted(lines - want)))
    names = (("a pin with a pkgrel compares it", "relpin"), ("an epoch wins over the version", "epochs"),
             ("only a provides with =version meets a versioned constraint", "libother>=1"),
             ("depends_x86_64 counts", "nosuch64"), ("checkdepends counts", "gone-too"),
             ("a versioned conflict that matches a repo package fails", "qux>=3"))
    for label, needle in names:
        check(label, any(needle in s for s in lines), out)
    quiet = ["FAIL %s:" % r for r in ("relok", "provider", "sonames", "split", "subrel", "needsubrel")]
    quiet += ["only-on-arm", "nosuch-opt", "quux<2", "conflicts code", "conflicting<2", "baz>=2.0", "libthing>=2",
              "depends libother:"]
    for needle in quiet:
        check("no line for %s" % needle, not any(needle in s for s in lines), out)

    # --stubs: a PKGBUILD per package that bash reads back as the recipe's metadata
    write_recipes(rules, {"epoched": srcinfo("epoched", "2.0", "3", ["epoch = 1", "replaces = old-epoched"])})
    stubs = os.path.join(TMP, "stubs")
    rc, out, err = run("--stubs", stubs, "--pkgbuilds", rules)
    check("--stubs writes a PKGBUILD per package, the split ones apart", rc == 0 and sorted(os.listdir(stubs)) == sorted(
        ["conflicting", "epochs", "epoched", "missing", "needsubrel", "provider", "relok", "relpin", "sonames",
         "split-a", "split-b", "subrel", "viaprov"]), (rc, out, err, os.listdir(stubs) if rc == 0 else ""))
    want = {
        "split-a": "split-a||1-1|x86_64|foo|||",
        "split-b": "split-b||1-1|x86_64||||",
        "subrel": "subrel||1.0-1.1|x86_64|split-a split-b|||",
        "epoched": "epoched|1|2.0-3|x86_64||||old-epoched",
        "provider": "provider||1-1|x86_64|viaprov|libthing=2.1 libother libge>=3||",
        "conflicting": "conflicting||1-1|x86_64|||qux>=3 quux<2 code conflicting<2|",
        "missing": "missing||1-1|x86_64|nosuch nosuch64|||",
    }
    read = "source \"$1\"; IFS=' '; printf '%s|%s|%s|%s|%s|%s|%s|%s\\n' \"$pkgname\" \"${epoch:-}\" \"$pkgver-$pkgrel\" " \
           "\"${arch[*]}\" \"${depends[*]}\" \"${provides[*]}\" \"${conflicts[*]}\" \"${replaces[*]}\""
    got = {}
    for name in want:
        r = subprocess.run(["bash", "-c", read, "_", os.path.join(stubs, name, "PKGBUILD")], capture_output=True, text=True)
        got[name] = r.stdout.strip() if r.returncode == 0 else "exit %d: %s" % (r.returncode, r.stderr.strip())
    check("bash reads each stand-in back: name, epoch, version, arch, depends, provides, conflicts, replaces",
          got == want, {k: v for k, v in got.items() if v != want[k]})
    rc, out, err = run("--stubs", stubs, "--pkgbuilds", rules)
    check("--stubs into a directory that is not empty: exit 1", rc == 1 and "not empty" in err, (rc, out, err))
    rc, out, err = run("--stubs", os.path.join(TMP, "stubs2"), "--db-dir", repos)
    check("--stubs with --db-dir exits 2", rc == 2, (rc, out, err))

    # bad usage and unreadable databases
    rc, out, err = run("--help")
    check("--help exits 0 with a usage: line", rc == 0 and out.startswith("usage: check-pkgdeps.py"), (rc, out[:60]))
    for args in (["--no-such-option"], ["--db-dir", repos, "--refresh"], ["--db-dir", repos, "--mirror", "x"],
                 ["--db-dir"], ["--mirror", "https://archive.archlinux.org/repos/2026/10/29"]):
        rc, out, err = run(*args)
        check("%s exits 2" % " ".join(a.replace(TMP, "$TMP") for a in args), rc == 2, (rc, out, err))
    partial = os.path.join(TMP, "partial")
    os.makedirs(partial)
    write_db(os.path.join(partial, "core.db"), [("foo", "1.0-3", [])])
    rc, out, err = run("--db-dir", partial, "--pkgbuilds", rules)
    check("a directory without extra.db and multilib.db: exit 1", rc == 1 and "extra.db" in err, (rc, out, err))
    broken = write_repos(os.path.join(TMP, "broken"))
    with open(os.path.join(broken, "extra.db"), "wb") as f:
        f.write(b"<html>not a database</html>")
    rc, out, err = run("--db-dir", broken, "--pkgbuilds", rules)
    check("a database that is not a tar: exit 1 with the reason", rc == 1 and "could not read" in err, (rc, out, err))
    empty = os.path.join(TMP, "no-recipes")
    os.makedirs(empty)
    rc, out, err = run("--db-dir", repos, "--pkgbuilds", empty)
    check("no .SRCINFO to read: exit 1", rc == 1 and "no */.SRCINFO" in err, (rc, out, err))
    check("nothing was downloaded", not os.path.exists(os.path.join(TMP, ".cache")), os.listdir(TMP))

if fails:
    print("pkgdeps-offline: %d of %d checks failed" % (fails, total))
    sys.exit(1)
print("pkgdeps-offline: %d checks passed (alpm's version rules, the incident of 2026-10-29, the fixtures)" % total)
