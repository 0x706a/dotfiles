#!/usr/bin/env python3
"""usage: gen-rofi-themes.py [--check] [theme ...]

Writes every theme's rofi.rasi (or the named themes') from one template, dotfiles/.config/rofi/theme.rasi.tmpl, and the theme's palette; prints the files it rewrote. A dev-time generator; commit the output.

The 17 rofi files are identical except for seven colours, so they are generated:
    dotfiles/.config/rofi/theme.rasi.tmpl   (layout, fonts, hairlines)
  + dotfiles/.config/themes/<t>/waybar.css  (base/surface0/surface1/text/subtext/red/accent)
  + dotfiles/.config/themes/<t>/palette.lua (accent, when waybar.css has none)
  = dotfiles/.config/themes/<t>/rofi.rasi   (committed — rofi reads it directly)

Run from anywhere:  python3 bin/gen-rofi-themes.py [theme ...]
No arguments = every theme dir. Idempotent; prints the files it rewrote.
See dotfiles/.config/rofi/README.md ("The generated theme").

  theme ...     theme dir ids under dotfiles/.config/themes (default: every theme)
  --check       write nothing; list each output that is not what its theme renders
                now, and exit 1 if one is (bin/check.sh §14). With no theme named it
                reads the themes git tracks
  -h, --help    this text

exit: 0 ok · 1 a theme failed to render, or --check found a stale output · 2 bad usage
see: dotfiles/.config/rofi/README.md
"""
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THEMES = os.path.join(ROOT, "dotfiles", ".config", "themes")
CHECK = False     # --check: render to memory and compare; write nothing
STALE = []        # --check: (output, why) for each output that is not current
RENDERED = set()  # every output this run rendered, relative to the repo
TMPL = os.path.join(ROOT, "dotfiles", ".config", "rofi", "theme.rasi.tmpl")

KEYS = {  # template token -> waybar.css @define-color name
    "BASE": "base", "SURFACE0": "surface0", "SURFACE1": "surface1",
    "TEXT": "text", "SUBTEXT": "subtext", "RED": "red", "ACCENT": "accent",
}


def define_colors(path):
    s = open(path, encoding="utf-8").read()
    return dict(re.findall(r"@define-color\s+(\S+)\s+(#[0-9a-fA-F]{6})\s*;", s))


def accent_from_palette(path):
    s = open(path, encoding="utf-8").read()
    m = re.search(r'accent\s*=\s*"rgba\(([0-9a-fA-F]{6})[0-9a-fA-F]{2}\)"', s)
    return "#" + m.group(1).lower() if m else None


def write(target, out):
    rel = os.path.relpath(target, ROOT)
    RENDERED.add(rel)
    old = open(target, encoding="utf-8").read() if os.path.exists(target) else None
    if old == out:
        return
    if CHECK:
        STALE.append((rel, "missing" if old is None else "differs"))
        return
    open(target, "w", encoding="utf-8").write(out)
    print("wrote", rel)


def render(theme):
    d = os.path.join(THEMES, theme)
    cols = define_colors(os.path.join(d, "waybar.css"))
    cols.setdefault("accent", accent_from_palette(os.path.join(d, "palette.lua")) or cols.get("blue"))
    missing = [k for k, v in KEYS.items() if not cols.get(v)]
    if missing:
        sys.exit(f"{theme}: waybar.css lacks {missing}")
    out = open(TMPL, encoding="utf-8").read()
    out = out.replace("{{NAME}}", theme)
    for tok, name in KEYS.items():
        out = out.replace("{{" + tok + "}}", cols[name].lower())
    target = os.path.join(d, "rofi.rasi")
    write(target, out)


def tracked(pathspec):
    """The files git tracks under pathspec, relative to the repo."""
    r = subprocess.run(["git", "-C", ROOT, "ls-files", "-z", "--", pathspec],
                       capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("git ls-files: " + (r.stderr.strip() or "failed"))
    return [p for p in r.stdout.split("\0") if p]


def tracked_themes():
    """The theme dirs git tracks. --check reads only these, so a theme a host keeps
    untracked under dotfiles/.config/themes cannot fail `dram check` there."""
    return sorted({p.split("/")[3] for p in tracked("dotfiles/.config/themes") if p.count("/") >= 4})


def report():
    """--check: list each stale output; 1 when there is one."""
    for rel, why in STALE:
        print(f"{rel}: {why}")
    if STALE:
        sys.stdout.flush()
        print(f"stale: python3 bin/{os.path.basename(__file__)}", file=sys.stderr)
    return 1 if STALE else 0


def _parse_args():
    """argparse over the module docstring: usage line, description, hidden flags."""
    import argparse
    doc = (__doc__ or "").strip().splitlines()
    ap = argparse.ArgumentParser(
        prog=doc[0].split()[1], usage=doc[0][len("usage: "):],
        description="\n".join(doc[1:]).strip(), add_help=False,
        formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-h", "--help", action="help", help=argparse.SUPPRESS)
    ap.add_argument("--check", action="store_true", help=argparse.SUPPRESS)
    ap.add_argument("theme", nargs="*", help=argparse.SUPPRESS)
    return ap.parse_args()


def main(args):
    global CHECK
    CHECK = args.check
    themes = args.theme or (tracked_themes() if CHECK else sorted(
        t for t in os.listdir(THEMES)
        if os.path.isdir(os.path.join(THEMES, t)) and t != "current"))
    for t in themes:
        render(t)
    return report() if CHECK else 0


if __name__ == "__main__":
    sys.exit(main(_parse_args()))
