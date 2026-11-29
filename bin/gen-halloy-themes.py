#!/usr/bin/env python3
"""usage: gen-halloy-themes.py [--check] [theme ...]

Writes one Halloy theme per dram theme (or per named theme) into dotfiles/.config/halloy/themes/, from the theme's palette and its terminal colours. A dev-time generator; commit the output.

Halloy, the chat role's IRC client, reads a theme from a TOML file in its themes
folder and picks it by the file's name: `theme = "letterpress-<t>"` in its
config.toml, which dram-theme writes on each switch. The chat is the printed
page again: every surface is the paper, panes and rules are 1 px hairlines,
body text is ink, ONE accent ink marks the unread dot, the focused pane, the
backlog rule and links, and the sixteen IRC colours are the terminal's own.

    dotfiles/.config/themes/<t>/waybar.css   base mantle text subtext overlay surface0
                                             surface1 red green yellow blue mauve
  + dotfiles/.config/themes/<t>/palette.lua  accent (the ONE accent ink)
  + dotfiles/.config/themes/<t>/kitty.conf   color0..color15
  = dotfiles/.config/halloy/themes/letterpress-<t>.toml

Mapping (palette field -> Halloy key, Halloy 2026.10's theme format):
    base                   general.background, buffer.background, background_title_bar,
                           buttons.primary.background
    mantle                 buffer.background_text_input, buttons.secondary.background
    mix(base, text, .18)   every border and rule: general.border, horizontal_rule,
                           buffer.border, date_rule (the Letterpress hairline, solid)
    mix(base, text, .30)   general.scrollbar
    mix(base, text, .06)   buttons.primary.background_hover
    text                   text.primary
    subtext                text.secondary, buffer.timestamp, topic, action (italic),
                           server messages, horizontal_rule_text, date_rule_text
    accent                 text.tertiary, unread_indicator, url, border_selected,
                           focus_border, backlog_rule(_text), buttons.primary.border_active
    mix(base, accent, .18) buffer.highlight: the tint behind a line that names you
    surface0               buttons.primary.background_selected, buttons.secondary hover,
                           buffer.focus_background
    surface1               buffer.selection, the selected hovers
    overlay (>= 3:1)       buffer.nickname_offline, text.trace
    kitty color4 (>= 4.5:1)  buffer.nickname: Halloy's default `unique` nick colours keep
                           its saturation and lightness and turn the hue per nick
    yellow (>= 3:1)        general.highlight_indicator
    green/red/yellow/blue/mauve (>= 4.5:1)  text.success/error/warning/info/debug;
                           yellow is also buffer.code
    kitty color0..color15  [formatting]: the IRC colours, as a terminal client maps them
                           (white 15, black 0, blue 4, green 2, red 9, brown 1,
                           magenta 5, orange 3, yellow 11, lightgreen 10, cyan 6,
                           lightcyan 14, lightblue 12, pink 13, grey 8, lightgrey 7)
"(>= n:1)": mixed toward the ink in 5 % steps until it reads at n:1 on the paper.

Run from anywhere:  python3 bin/gen-halloy-themes.py [theme ...]
No arguments = every theme dir. Idempotent; prints the files it rewrote.
See dotfiles/.config/halloy/README.md.

  theme ...     theme dir ids under dotfiles/.config/themes (default: every theme)
  --check       write nothing; list each output that is not what its theme renders
                now, and exit 1 if one is (bin/check.sh §14). With no theme named it
                reads the themes git tracks, and also lists a tracked output that
                no theme renders any more
  -h, --help    this text

exit: 0 ok · 1 a theme failed to render, or --check found a stale output · 2 bad usage
see: dotfiles/.config/halloy/README.md
"""
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THEMES = os.path.join(ROOT, "dotfiles", ".config", "themes")
OUT = os.path.join(ROOT, "dotfiles", ".config", "halloy", "themes")
CHECK = False     # --check: render to memory and compare; write nothing
STALE = []        # --check: (output, why) for each output that is not current
RENDERED = set()  # every output this run rendered, relative to the repo

NEEDED = ["base", "mantle", "text", "subtext", "overlay", "surface0", "surface1",
          "red", "green", "yellow", "blue", "mauve"]
HAIRLINE = 0.18   # the Letterpress rule: text at 18 % over the paper
TEXT = 4.5        # what a line of text must reach on the paper
MARK = 3.0        # what a dot or a faint word must reach
# Halloy's [formatting] name -> the terminal colour it takes
IRC = (("white", 15), ("black", 0), ("blue", 4), ("green", 2), ("red", 9), ("brown", 1),
       ("magenta", 5), ("orange", 3), ("yellow", 11), ("lightgreen", 10), ("cyan", 6),
       ("lightcyan", 14), ("lightblue", 12), ("pink", 13), ("grey", 8), ("lightgrey", 7))


# ---- colour maths -------------------------------------------------------------
def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hexs(c):
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(v))) for v in c)


def mix(a, b, t):  # t=0 -> a, t=1 -> b
    a, b = rgb(a), rgb(b)
    return hexs(tuple(a[i] + (b[i] - a[i]) * t for i in range(3)))


def luminance(h):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(v) for v in rgb(h))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def readable(ink, paper, toward, minimum):
    """Mix `ink` toward `toward` (the body ink) in 5 % steps until it reads on the paper."""
    for i in range(21):
        c = mix(ink, toward, i / 20)
        if contrast(c, paper) >= minimum:
            return c
    return toward


# ---- inputs -------------------------------------------------------------------
def define_colors(path):
    s = open(path, encoding="utf-8").read()
    return {k: v.lower() for k, v in re.findall(r"@define-color\s+(\S+)\s+(#[0-9a-fA-F]{6})\s*;", s)}


def accent_from_palette(path):
    # palette.lua is `return { accent = "rgba(RRGGBBAA)", ... }`; the alpha is Hyprland's
    s = open(path, encoding="utf-8").read()
    m = re.search(r'^\s*accent\s*=\s*"rgba\(([0-9a-fA-F]{6})[0-9a-fA-F]{2}\)"', s, re.M)
    return "#" + m.group(1).lower() if m else None


def kitty_ansi(path):
    s = open(path, encoding="utf-8").read()
    return {int(n): v.lower() for n, v in re.findall(r"^color(\d+)\s+(#[0-9a-fA-F]{6})", s, re.M)}


def theme_title(path):
    # the first line of waybar.css is `/* <Name> — waybar palette ... */`
    s = open(path, encoding="utf-8").readline()
    m = re.match(r"/\*\s*(.+?)\s+—", s)
    return m.group(1) if m else os.path.basename(os.path.dirname(path))


# ---- the mapping ----------------------------------------------------------------
def derive(c, accent, ansi):
    paper, text = c["base"], c["text"]
    v = dict(c)
    v["accent"] = accent
    v["hairline"] = mix(paper, text, HAIRLINE)
    v["scrollbar"] = mix(paper, text, 0.30)
    v["hover"] = mix(paper, text, 0.06)
    v["tint"] = mix(paper, accent, 0.18)
    v["selected_hover"] = mix(c["surface1"], text, 0.10)
    v["faint"] = readable(c["overlay"], paper, text, MARK)
    v["mention"] = readable(c["yellow"], paper, text, MARK)
    v["nick"] = readable(ansi.get(4, c["blue"]), paper, text, TEXT)
    for k in ("green", "red", "yellow", "blue", "mauve"):
        v["ink_" + k] = readable(c[k], paper, text, TEXT)
    return v


def render(theme, name, v, ansi):
    def q(x):
        return f'"{x}"'
    L = [
        f"# {name} — Halloy theme (Letterpress: paper, ink, one accent; generated by bin/gen-halloy-themes.py",
        f"# from dotfiles/.config/themes/{theme}/; do not edit, regenerate). Picked as theme = \"letterpress-{theme}\".",
        "",
        "[general]",
        f"background = {q(v['base'])}",
        f"border = {q(v['hairline'])}",
        f"horizontal_rule = {q(v['hairline'])}",
        f"horizontal_rule_text = {q(v['subtext'])}",
        f"scrollbar = {q(v['scrollbar'])}",
        f"unread_indicator = {q(v['accent'])}",
        f"highlight_indicator = {q(v['mention'])}",
        "",
        "[text]",
        f"primary = {q(v['text'])}",
        f"secondary = {q(v['subtext'])}",
        f"tertiary = {q(v['accent'])}",
        f"success = {q(v['ink_green'])}",
        f"error = {q(v['ink_red'])}",
        f"warning = {q(v['ink_yellow'])}",
        f"info = {q(v['ink_blue'])}",
        f"debug = {q(v['ink_mauve'])}",
        f"trace = {q(v['faint'])}",
        "",
        "[buffer]",
        f"action = {{ color = {q(v['subtext'])}, font_style = \"italic\" }}",
        f"background = {q(v['base'])}",
        f"background_text_input = {q(v['mantle'])}",
        f"background_title_bar = {q(v['base'])}",
        f"border = {q(v['hairline'])}",
        f"border_selected = {q(v['accent'])}",
        f"code = {q(v['ink_yellow'])}",
        f"focus_border = {q(v['accent'])}",
        f"focus_background = {q(v['surface0'])}",
        f"highlight = {q(v['tint'])}",
        f"nickname = {q(v['nick'])}",
        f"nickname_offline = {q(v['faint'])}",
        f"selection = {q(v['surface1'])}",
        f"timestamp = {q(v['subtext'])}",
        f"topic = {q(v['subtext'])}",
        f"url = {q(v['accent'])}",
        f"backlog_rule = {q(v['accent'])}",
        f"backlog_rule_text = {q(v['accent'])}",
        f"date_rule = {q(v['hairline'])}",
        f"date_rule_text = {q(v['subtext'])}",
        "",
        "[buffer.server_messages]",
        f"standard_reply_fail = {q(v['ink_red'])}",
        f"standard_reply_warn = {q(v['ink_yellow'])}",
        f"default = {q(v['subtext'])}",
        "",
        "[buttons.primary]",
        f"background = {q(v['base'])}",
        f"background_hover = {q(v['hover'])}",
        f"background_selected = {q(v['surface0'])}",
        f"background_selected_hover = {q(v['surface1'])}",
        f"border_active = {q(v['accent'])}",
        "",
        "[buttons.secondary]",
        f"background = {q(v['mantle'])}",
        f"background_hover = {q(v['surface0'])}",
        f"background_selected = {q(v['surface1'])}",
        f"background_selected_hover = {q(v['selected_hover'])}",
        f"border_active = {q(v['hairline'])}",
        "",
        "# The IRC colours are the terminal's own (kitty.conf color0..color15)",
        "[formatting]",
    ]
    L += [f"{k} = {q(ansi[n])}" for k, n in IRC]
    return "\n".join(L) + "\n"


def write(target, out):
    rel = os.path.relpath(target, ROOT)
    RENDERED.add(rel)
    old = open(target, encoding="utf-8").read() if os.path.exists(target) else None
    if old == out:
        return
    if CHECK:
        STALE.append((rel, "missing" if old is None else "differs"))
        return
    os.makedirs(os.path.dirname(target), exist_ok=True)
    open(target, "w", encoding="utf-8").write(out)
    print("wrote", rel)


def render_theme(theme):
    d = os.path.join(THEMES, theme)
    cols = define_colors(os.path.join(d, "waybar.css"))
    missing = [k for k in NEEDED if not cols.get(k)]
    if missing:
        sys.exit(f"{theme}: waybar.css lacks {missing}")
    accent = accent_from_palette(os.path.join(d, "palette.lua")) or cols.get("accent")
    if not accent:
        sys.exit(f"{theme}: no accent in palette.lua or waybar.css")
    ansi = kitty_ansi(os.path.join(d, "kitty.conf"))
    gaps = [f"color{n}" for _, n in IRC if n not in ansi]
    if gaps:
        sys.exit(f"{theme}: kitty.conf lacks {gaps}")
    name = theme_title(os.path.join(d, "waybar.css"))
    v = derive(cols, accent, ansi)
    write(os.path.join(OUT, f"letterpress-{theme}.toml"), render(theme, name, v, ansi))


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
        gone = any(why == "not generated any more" for _, why in STALE)
        print(f"stale: python3 bin/{os.path.basename(__file__)}"
              + ("; git rm what is not generated any more" if gone else ""), file=sys.stderr)
    return 1 if STALE else 0


def orphans(folder):
    """--check on a full run: a tracked output under folder that no theme renders."""
    for p in tracked(folder):
        if p not in RENDERED:
            STALE.append((p, "not generated any more"))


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
        render_theme(t)
    if CHECK and not args.theme:
        orphans(os.path.relpath(OUT, ROOT))
    return report() if CHECK else 0


if __name__ == "__main__":
    sys.exit(main(_parse_args()))
