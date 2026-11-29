#!/usr/bin/env python3
"""usage: new-theme.py <id> --like <theme> --menu-name <drink> [--title <name>]

Adds a theme: copies the closest one, names the copy, runs every generator for it and the schema check, and prints what is left to do by hand. A dev-time tool; it changes nothing outside the repo and commits nothing.

    python3 bin/new-theme.py teak --like washi --menu-name "Sazerac"

  1. checks the names: the id is lower-case letters, digits and hyphens and no theme
     has it; the drink is no theme's MENU_NAME (in any case) nor id, and holds none of
     " $ ` \\ / and no leading hyphen; the title is no theme's.
  2. copies dotfiles/.config/themes/<like>/ to dotfiles/.config/themes/<id>/, all 15 files;
     washi is the closest start for a dark theme, washi-day for a light one.
  3. names the copy: the first comment line of each hand-written file carries the title,
     and meta.sh gets YAZI_FLAVOR="letterpress-<id>", MENU_NAME="<drink>" and
     VSCODIUM_THEME="Letterpress — <drink>". GTK_THEME_NAME, COLOR_SCHEME and BAT_THEME
     stay <like>'s, so the copy is light or dark as its source is.
  4. runs bin/gen-themes.py <id>: the eight generators, then bin/check-themes.py --all.
     The copy still has <like>'s colours, so the check passes or fails as <like> would
     without its waivers (the contrast floors bind a new theme).
  5. prints the hand steps: the colours, the accent contract, the check, the docs.

  <id>              the new theme's directory name, the stable id
  --like <theme>    the theme to copy (washi or washi-day, or any other id)
  --menu-name <drink>  the name the bar, the picker and the notifications show
  --title <name>    the palette's name in the file headers and the btop, cava, yazi and
                    Halloy outputs (default: the id in title case, teak-oil -> Teak Oil)
  -h, --help        this text

exit: 0 the theme was made and the check passed · 1 a name was refused, or the
generators or the check failed (the copy stays, to fix and re-run gen-themes.py) · 2 bad usage
see: dotfiles/.config/themes/README.md
"""
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THEMES = os.path.join(ROOT, "dotfiles", ".config", "themes")
# file -> the first line(s) the copy gets: {T} is the title
HEADERS = {
    "waybar.css": "/* {T} — waybar palette (imported by waybar/style.css) */",
    "swaync.css": "/* {T} — swaync palette (imported by swaync/style.css) */",
    "swayosd.css": "/* {T} — swayosd palette (imported by swayosd/style.css) */",
    "hyprlock.conf": "# {T} — hyprlock palette (sourced by hypr/hyprlock.conf)",
    "palette.lua": "-- {T} — Hyprland palette (loaded by hyprland.lua via dofile)",
    "kitty.conf": "# {T} — kitty colors (included by kitty/kitty.conf)",
    "satty.toml": "# {T} — satty annotation palette (spliced into ~/.config/satty/config.toml by dram-theme)\n"
                  "# One line: dram-theme replaces the `palette = [...]` line with sed.",
    "meta.sh": "# {T} — non-include theme metadata (sourced by dram-theme)",
}


def die(msg):
    print("new-theme: " + msg, file=sys.stderr)
    sys.exit(1)


def themes():
    return sorted(t for t in os.listdir(THEMES) if t != "current" and os.path.isdir(os.path.join(THEMES, t)))


def menu_name(theme):
    s = open(os.path.join(THEMES, theme, "meta.sh"), encoding="utf-8").read()
    m = re.search(r'^MENU_NAME="([^"]*)"', s, re.M)
    return m.group(1) if m else ""


def title(theme):
    m = re.match(r"/\*\s*(.+?)\s+—", open(os.path.join(THEMES, theme, "waybar.css"), encoding="utf-8").readline())
    return m.group(1) if m else ""


def strip_header(text, name):
    """The file without its leading comment block: a /* */ block for CSS, the run of
    `#` or `--` lines for the rest."""
    lines = text.splitlines(keepends=True)
    if name.endswith(".css"):
        if not lines or not lines[0].lstrip().startswith("/*"):
            return text
        for i, line in enumerate(lines):
            if "*/" in line:
                return "".join(lines[i + 1:])
        return text
    mark = "--" if name.endswith(".lua") else "#"
    i = 0
    while i < len(lines) and lines[i].startswith(mark):
        i += 1
    return "".join(lines[i:])


def set_meta(text, key, value):
    out, n = re.subn(r'^(%s=)"[^"]*"' % key, lambda m: m.group(1) + '"%s"' % value, text, flags=re.M)
    if n != 1:
        die(f"meta.sh of the copy has {n} {key}= lines, want one")
    return out


def check_names(tid, like, drink, ttl):
    have = themes()
    if not re.match(r"^[a-z0-9][a-z0-9-]*$", tid) or tid == "current":
        die(f"{tid!r}: an id is lower-case letters, digits and hyphens, and not 'current'")
    if tid in have:
        die(f"{tid!r} is a theme already: dotfiles/.config/themes/{tid}/")
    if like not in have:
        die(f"--like {like!r}: no such theme (one of: {' '.join(have)})")
    if not drink.strip() or drink != drink.strip():
        die("--menu-name: give a name, with no space at either end")
    if re.search(r'["$`\\/]', drink) or drink.startswith("-") or drink in ("current", ".", ".."):
        die(f"--menu-name {drink!r}: no \" $ ` \\ or /, no leading hyphen, not current . ..: "
            "meta.sh quotes it for the shell and `dram theme` refuses the rest")
    for t in have:
        if menu_name(t).lower() == drink.lower():
            die(f"--menu-name {drink!r}: {t} is called that on the bar")
        if t == drink.lower():
            die(f"--menu-name {drink!r}: that is the id of a theme")
    if "—" in ttl or "*/" in ttl or not ttl.strip():
        die(f"--title {ttl!r}: give a name without an em dash or */")
    for t in have:
        if title(t).lower() == ttl.lower():
            die(f"--title {ttl!r}: {t} carries that name; pick another with --title")


def make(tid, like, drink, ttl):
    src, dst = os.path.join(THEMES, like), os.path.join(THEMES, tid)
    shutil.copytree(src, dst)
    for name, head in HEADERS.items():
        path = os.path.join(dst, name)
        body = strip_header(open(path, encoding="utf-8").read(), name)
        open(path, "w", encoding="utf-8").write(head.format(T=ttl) + "\n" + body)
    path = os.path.join(dst, "meta.sh")
    s = open(path, encoding="utf-8").read()
    s = s.replace(f"letterpress-{like}", f"letterpress-{tid}")
    s = set_meta(s, "YAZI_FLAVOR", f"letterpress-{tid}")
    s = set_meta(s, "MENU_NAME", drink)
    s = set_meta(s, "VSCODIUM_THEME", f"Letterpress — {drink}")
    open(path, "w", encoding="utf-8").write(s)
    print(f"made dotfiles/.config/themes/{tid}/ from {like}: {drink} on the bar, {ttl} in the files", flush=True)


def hand_steps(tid, like, ok):
    d = f"dotfiles/.config/themes/{tid}"
    meta = open(os.path.join(THEMES, tid, "meta.sh"), encoding="utf-8").read()
    scheme = re.search(r'^COLOR_SCHEME="([^"]*)"', meta, re.M)
    bat = re.search(r'^BAT_THEME="([^"]*)"', meta, re.M)
    print(f"""
{"The check passed" if ok else "The check failed: the lines above say why"}, and the theme still wears {like}'s colours.
Left by hand (dotfiles/.config/themes/README.md, "Adding a theme"):
  1. the palette: the 21 slots and the accent in {d}/waybar.css
  2. the same colours in swaync.css, swayosd.css, hyprlock.conf (rgba), kitty.conf
     (foreground, background, the selection and cursor, color0-15, the borders,
     url_color, cursor_trail_color), fzf.opts and satty.toml
  3. palette.lua: accent, accent_dim, active1, active2, inactive, shadow
  4. the accent: one hex in the six places of the accent contract
  5. meta.sh keeps {like}'s {scheme.group(1) if scheme else "COLOR_SCHEME"} and BAT_THEME="{bat.group(1) if bat else ""}":
     change COLOR_SCHEME and GTK_THEME_NAME together if the paper turns light or dark
  6. regenerate and check, until it passes: python3 bin/gen-themes.py {tid}
  7. a ported palette: its license in REUSE.toml and a row in the themes README's
     "Where the palettes come from"
  8. the row in docs/design/README.md "The themes", and the theme count where the
     docs give it (git grep -n -i -E 'seventeen|[0-9]+ themes')
  9. git add {d} dotfiles/.config/yazi/flavors/letterpress-{tid}.yazi \\
       dotfiles/.config/halloy/themes/letterpress-{tid}.toml dotfiles/.vscode/extensions/letterpress-themes
     and on a host, after the release: dram theme {tid}""")


def _parse_args():
    """argparse over the module docstring: usage line, description, hidden flags."""
    import argparse
    doc = (__doc__ or "").strip().splitlines()
    ap = argparse.ArgumentParser(
        prog=doc[0].split()[1], usage=doc[0][len("usage: "):],
        description="\n".join(doc[1:]).strip(), add_help=False,
        formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-h", "--help", action="help", help=argparse.SUPPRESS)
    ap.add_argument("id", help=argparse.SUPPRESS)
    ap.add_argument("--like", required=True, help=argparse.SUPPRESS)
    ap.add_argument("--menu-name", required=True, help=argparse.SUPPRESS)
    ap.add_argument("--title", help=argparse.SUPPRESS)
    return ap.parse_args()


def main(args):
    ttl = args.title or " ".join(w.capitalize() for w in args.id.split("-"))
    check_names(args.id, args.like, args.menu_name, ttl)
    make(args.id, args.like, args.menu_name, ttl)
    rc = subprocess.call([sys.executable, "-I", os.path.join(ROOT, "bin", "gen-themes.py"), args.id])
    hand_steps(args.id, args.like, rc == 0)
    return 0 if rc == 0 else 1


if __name__ == "__main__":
    sys.exit(main(_parse_args()))
