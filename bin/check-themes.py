#!/usr/bin/env python3
"""usage: check-themes.py [--all]

The theme-schema invariants, nix-free; run by bin/check.sh §14 (`dram check`).
Reads every dotfiles/.config/themes/<id>/ that git tracks and prints every rule that
fails, then every warning. A theme a host keeps untracked is not read, so it cannot
fail `dram check` there; --all reads every theme directory on disk instead, which is
what bin/new-theme.py and bin/gen-themes.py run before a new theme is committed.

The apps assume every theme dir has the same shape
(dotfiles/.config/themes/README.md → "What each theme file controls"; handbook 6
→ "Adding a theme"), and dram-theme / waybar / the picker read meta.sh by name.
Nothing else enforces that, so this does:

  1. every theme has the same file set as every other.
  2. the hand-written palette files define the same key set in every theme:
     @define-color names in waybar.css, swaync.css, swayosd.css;
     $vars in hyprlock.conf; keys in palette.lua; colour keys in kitty.conf.
     Each @define-color is #rrggbb and each palette.lua colour "rgba(rrggbbaa)":
     the generators and the switcher read no other spelling.
  3. meta.sh sources under bash and sets the six keys (GTK_THEME_NAME, COLOR_SCHEME,
     BAT_THEME, YAZI_FLAVOR, VSCODIUM_THEME, MENU_NAME), each once as KEY="value" at
     the start of a line, which is the one form dram-theme's sed and the generators'
     regexes read; MENU_NAME is unique (case-insensitive), is no other theme's id, and
     is a name `dram theme` takes (no slash, no leading hyphen, not current . ..).
  4. VSCODIUM_THEME == "Letterpress — <MENU_NAME>" (gen-vscode-themes.py's label).
  5. YAZI_FLAVOR == "letterpress-<id>" and
     dotfiles/.config/yazi/flavors/<YAZI_FLAVOR>.yazi/ exists; the Halloy theme
     dotfiles/.config/halloy/themes/letterpress-<id>.toml exists.
  6. the accent is one hex across the hand-written slots: waybar @accent,
     swaync @accent, swayosd @osd-progress, hyprlock $accent,
     palette.lua accent, kitty cursor_trail_color — except the documented
     EXCEPTIONS below.
  7. light or dark is said once and agrees: COLOR_SCHEME is prefer-dark or
     prefer-light, GTK_THEME_NAME is adw-gtk3-dark or adw-gtk3 to match, and the
     paper (waybar @base) is dark or light to match.
  8. the id is lower-case letters, digits and hyphens; waybar.css's first line
     names the theme (`/* <Name> — ...`), and no two themes share that name, which
     the btop, cava and yazi outputs carry.
  9. contrast, WCAG 2 from each theme's own colours, for the pairs its files define:
       ink on paper      waybar text/base, kitty foreground/background,
                         fzf fg/bg                       4.5:1, a warning below 7:1
       accent on paper   waybar accent/base              3:1
       selected text     kitty selection_foreground/selection_background,
                         fzf fg+/bg+ and fg/selected-bg  4.5:1
       inactive text     waybar subtext/base, kitty
                         inactive_tab_foreground/inactive_tab_background
                                                         3:1, a warning below 4.5:1
     A pair below its floor fails, unless CONTRAST_WAIVERS lists it: those were
     below it on 2026-11-29, when this rule was added, and only warn.
 10. the day and night pair dram-theme-auto follows: both themes exist, the day
     one is light and the night one dark.

  --all         read every theme directory on disk, tracked or not
  -h, --help    this text

exit: 0 ok, warnings or not · 1 a rule failed · 2 bad usage
see: dotfiles/.config/themes/README.md
"""
import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THEMES = os.path.join(REPO, "dotfiles/.config/themes")
FLAVORS = os.path.join(REPO, "dotfiles/.config/yazi/flavors")
HALLOY = os.path.join(REPO, "dotfiles/.config/halloy/themes")
AUTO = os.path.join(REPO, "dotfiles/.local/bin/dram-theme-auto")
META_KEYS = ("GTK_THEME_NAME", "COLOR_SCHEME", "BAT_THEME", "YAZI_FLAVOR", "VSCODIUM_THEME", "MENU_NAME")
CSS_FILES = ("waybar.css", "swaync.css", "swayosd.css")
LUA_COLORS = ("accent", "accent_dim", "active1", "active2", "inactive", "shadow")
GTK_FOR = {"prefer-dark": "adw-gtk3-dark", "prefer-light": "adw-gtk3"}
# (theme id, slot) -> why this slot may differ from waybar @accent
EXCEPTIONS = {
    ("solarized-paper", "swayosd @osd-progress"):
        "#826200 (the theme's @yellow) instead of #b58900: darkened so the OSD bar reads on the paper; "
        "lifting the whole accent is a design decision, not a fix (2026-10-07)",
}
# rule 9: (kind, file, foreground key, background key, floor, warn below)
CONTRAST = (
    ("ink on paper", "waybar.css", "text", "base", 4.5, 7.0),
    ("ink on paper", "kitty.conf", "foreground", "background", 4.5, 7.0),
    ("ink on paper", "fzf.opts", "fg", "bg", 4.5, 7.0),
    ("accent on paper", "waybar.css", "accent", "base", 3.0, None),
    ("selected text", "kitty.conf", "selection_foreground", "selection_background", 4.5, None),
    ("selected text", "fzf.opts", "fg+", "bg+", 4.5, None),
    ("selected text", "fzf.opts", "fg", "selected-bg", 4.5, None),
    ("inactive text", "waybar.css", "subtext", "base", 3.0, 4.5),
    ("inactive text", "kitty.conf", "inactive_tab_foreground", "inactive_tab_background", 3.0, 4.5),
)
# (theme id, "file fg/bg") below the floor on 2026-11-29, when rule 9 was added, after the
# palette retune of that day: they warn instead of failing. Drop an entry once its theme passes.
CONTRAST_WAIVERS = {
    ("aqua", "kitty.conf selection_foreground/selection_background"),
    ("cassette", "kitty.conf selection_foreground/selection_background"),
    ("catppuccin-latte", "kitty.conf selection_foreground/selection_background"),
    ("everforest", "kitty.conf selection_foreground/selection_background"),
    ("gruvbox-dark", "kitty.conf selection_foreground/selection_background"),
    ("mountains", "kitty.conf selection_foreground/selection_background"),
    ("soft-color", "kitty.conf selection_foreground/selection_background"),
    ("washi", "kitty.conf selection_foreground/selection_background"),
    ("catppuccin-latte", "fzf.opts fg/selected-bg"),
    ("rose-pine", "fzf.opts fg/selected-bg"),
    ("solarized-paper", "fzf.opts fg/selected-bg"),
    ("solarized-paper", "waybar.css accent/base"),
}
FAILS = []
WARNS = []


def fail(msg):
    FAILS.append(msg)


def warn(msg):
    WARNS.append(msg)


def read(theme, name):
    with open(os.path.join(THEMES, theme, name), encoding="utf-8") as f:
        return f.read()


def define_colors(text):
    """@define-color NAME VALUE; -> {NAME: VALUE}"""
    return {k: v.strip() for k, v in re.findall(r"@define-color\s+(\S+)\s+([^;]+);", text)}


def hyprlock_vars(text):
    return {k: v.strip() for k, v in re.findall(r"^\$(\w+)\s*=\s*(.+?)\s*$", text, re.M)}


def palette_lua(text):
    return {k: v.rstrip(",").strip() for k, v in re.findall(r"^\s*(\w+)\s*=\s*(.+?),?\s*(?:--.*)?$", text, re.M)}


def kitty_colors(text):
    return dict(re.findall(r"^(\w+)\s+(#[0-9a-fA-F]{6})\s*$", text, re.M))


def fzf_colors(text):
    """--color=name:#rrggbb,... -> {name: #rrggbb}; a colour fzf takes by name is skipped"""
    return {k: v for k, v in re.findall(r"(?:^|[=,])([a-z+-]+):(#[0-9a-fA-F]{6})\b", text, re.M)}


def source_meta(theme):
    """Source meta.sh in a bash subshell (it is `.`-sourced by dram-theme the same way)."""
    path = os.path.join(THEMES, theme, "meta.sh")
    script = ('set -e; . "$1"; for k in ' + " ".join(META_KEYS) +
              '; do printf "%s=%s\\0" "$k" "${!k-__UNSET__}"; done')
    out = subprocess.run(["bash", "-c", script, "_", path], capture_output=True, text=True)
    if out.returncode != 0:
        fail("%s/meta.sh does not source under bash: %s" % (theme, out.stderr.strip()))
        return None
    d = dict(kv.split("=", 1) for kv in out.stdout.split("\0") if kv)
    text = read(theme, "meta.sh")
    for k in META_KEYS:
        if d.get(k, "__UNSET__") == "__UNSET__":
            fail("%s/meta.sh: %s is not set" % (theme, k))
            continue
        lines = re.findall(r'^%s="([^"]*)"' % k, text, re.M)
        if len(lines) != 1 or lines[0] != d[k]:
            fail('%s/meta.sh: %s must be one line %s="<value>" at the start of a line, '
                 "the form dram-theme and the generators read" % (theme, k, k))
    return d


def rgba_hex(v):
    """hyprlock `rgba(r, g, b, a)` -> #rrggbb (lower-case), else the value as is."""
    m = re.match(r"rgba\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,", v)
    return "#%02x%02x%02x" % tuple(int(m.group(i)) for i in (1, 2, 3)) if m else v.lower()


def lua_hex(v):
    """palette.lua `"rgba(rrggbbaa)"` -> #rrggbb, else the value as is."""
    m = re.match(r'"rgba\(([0-9a-fA-F]{6})[0-9a-fA-F]{2}\)"$', v)
    return "#" + m.group(1).lower() if m else v.lower()


def luminance(h):
    """WCAG 2 relative luminance of #rrggbb."""
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(int(h[i:i + 2], 16)) for i in (1, 3, 5))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def is_light(paper):
    """A light paper sets black at more contrast than white."""
    return contrast(paper, "#000000") > contrast(paper, "#ffffff")


def day_night_pair():
    """(day, night) as dram-theme-auto names them, or None when it cannot be read."""
    try:
        with open(AUTO, encoding="utf-8") as f:
            m = re.search(r'^DAY_THEME,\s*NIGHT_THEME\s*=\s*"([^"]+)",\s*"([^"]+)"', f.read(), re.M)
    except OSError:
        return None
    return (m.group(1), m.group(2)) if m else None


def tracked_themes():
    """The theme dirs git tracks that are on disk."""
    r = subprocess.run(["git", "-C", REPO, "ls-files", "-z", "--", "dotfiles/.config/themes"],
                       capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("git ls-files: " + (r.stderr.strip() or "failed"))
    return sorted({p.split("/")[3] for p in r.stdout.split("\0") if p.count("/") >= 4}
                  - {"current"})


def disk_themes():
    return sorted(t for t in os.listdir(THEMES)
                  if t != "current" and os.path.isdir(os.path.join(THEMES, t)))


def check_contrast(themes, filesets, colors):
    """Rule 9. colors: theme -> file -> {key: #rrggbb}. Returns the number of pairs measured."""
    measured = 0
    below_warn = {}   # kind -> ["theme file fg/bg n:1", ...]
    waived, fixed = [], []
    for t in themes:
        for kind, f, fg, bg, floor, soft in CONTRAST:
            if f not in filesets[t]:
                continue
            cols = colors[t].get(f, {})
            a, b = cols.get(fg, ""), cols.get(bg, "")
            if not (re.match(r"^#[0-9a-fA-F]{6}$", a) and re.match(r"^#[0-9a-fA-F]{6}$", b)):
                continue   # the file does not define this pair as two colours
            measured += 1
            pair = "%s %s/%s" % (f, fg, bg)
            ratio = contrast(a, b)
            where = "%s %s %.2f:1" % (t, pair, ratio)
            if ratio < floor:
                if (t, pair) in CONTRAST_WAIVERS:
                    waived.append("%s < %g" % (where, floor))
                else:
                    fail("%s: %s %s is %.2f:1 (%s on %s), below %g:1" % (t, kind, pair, ratio, a, b, floor))
            elif (t, pair) in CONTRAST_WAIVERS:
                fixed.append("%s %s" % (t, pair))
            if soft and floor <= ratio < soft:
                below_warn.setdefault((kind, soft), []).append(where)
    if waived:
        warn("contrast below the floor in %d pair(s) of existing themes, waived until they are "
             "fixed (CONTRAST_WAIVERS): %s" % (len(waived), "; ".join(waived)))
    if fixed:
        warn("CONTRAST_WAIVERS lists pairs that pass now; drop them: %s" % ", ".join(fixed))
    for (kind, soft), where in sorted(below_warn.items()):
        warn("contrast: %s below %g:1 in %d pair(s): %s" % (kind, soft, len(where), "; ".join(where)))
    return measured


def main(all_dirs):
    themes = disk_themes() if all_dirs else [t for t in tracked_themes() if os.path.isdir(os.path.join(THEMES, t))]
    if len(themes) < 2:
        fail("fewer than two theme dirs under dotfiles/.config/themes")
        return
    # 1. file set
    filesets = {t: sorted(os.listdir(os.path.join(THEMES, t))) for t in themes}
    ref_t, ref = themes[0], filesets[themes[0]]
    for t in themes[1:]:
        if filesets[t] != ref:
            fail("%s: file set differs from %s: extra %s, missing %s" % (
                t, ref_t, sorted(set(filesets[t]) - set(ref)), sorted(set(ref) - set(filesets[t]))))
    # 2. key sets per hand-written file (+ collect the accent slots for 6, the colours for 9)
    keysets = {}   # file -> theme -> frozenset(keys)
    accents = {}   # theme -> [(slot, value)]
    colors = {}    # theme -> file -> {key: value}
    for t in themes:
        acc, colors[t] = [], {}
        for f in CSS_FILES:
            if f not in filesets[t]:
                continue
            dc = define_colors(read(t, f))
            colors[t][f] = dc
            keysets.setdefault(f, {})[t] = frozenset(dc)
            bad = sorted(k for k, v in dc.items() if not re.match(r"^#[0-9a-fA-F]{6}$", v))
            if bad:
                fail("%s/%s: not #rrggbb: %s" % (t, f, ", ".join("%s %s" % (k, dc[k]) for k in bad)))
            app = f[:-4]
            if f == "swayosd.css":
                acc.append(("swayosd @osd-progress", dc.get("osd-progress", "").lower()))
            else:
                acc.append(("%s @accent" % app, dc.get("accent", "").lower()))
        if "hyprlock.conf" in filesets[t]:
            hv = hyprlock_vars(read(t, "hyprlock.conf"))
            keysets.setdefault("hyprlock.conf", {})[t] = frozenset(hv)
            acc.append(("hyprlock $accent", rgba_hex(hv.get("accent", ""))))
        if "palette.lua" in filesets[t]:
            pl = palette_lua(read(t, "palette.lua"))
            keysets.setdefault("palette.lua", {})[t] = frozenset(pl)
            acc.append(("palette.lua accent", lua_hex(pl.get("accent", ""))))
            bad = sorted(k for k in LUA_COLORS if k in pl and not lua_hex(pl[k]).startswith("#"))
            if bad:
                fail('%s/palette.lua: not "rgba(rrggbbaa)": %s' % (t, ", ".join(bad)))
        if "kitty.conf" in filesets[t]:
            kc = kitty_colors(read(t, "kitty.conf"))
            colors[t]["kitty.conf"] = kc
            keysets.setdefault("kitty.conf", {})[t] = frozenset(kc)
            acc.append(("kitty cursor_trail_color", kc.get("cursor_trail_color", "").lower()))
        if "fzf.opts" in filesets[t]:
            colors[t]["fzf.opts"] = fzf_colors(read(t, "fzf.opts"))
        accents[t] = acc
    for f, per in keysets.items():
        allk = frozenset().union(*per.values())
        for t in themes:
            if t not in per:
                continue
            missing = sorted(allk - per[t])
            if missing:
                fail("%s/%s: missing keys other themes define: %s" % (t, f, " ".join(missing)))
    # 3-5, 7. meta.sh
    names, schemes = {}, {}
    for t in themes:
        if "meta.sh" not in filesets[t]:
            continue
        d = source_meta(t)
        if d is None:
            continue
        name = d.get("MENU_NAME", "")
        if name and name != "__UNSET__":
            names.setdefault(name.lower(), []).append(t)
            if "/" in name or name.startswith("-") or name in ("current", ".", ".."):
                fail("%s/meta.sh: MENU_NAME=%r: `dram theme` refuses a name with a slash, a leading "
                     "hyphen, current, . or .." % (t, name))
        want = "Letterpress — " + name
        if d.get("VSCODIUM_THEME") != want:
            fail("%s/meta.sh: VSCODIUM_THEME=%r, want %r" % (t, d.get("VSCODIUM_THEME"), want))
        if d.get("YAZI_FLAVOR") != "letterpress-" + t:
            fail("%s/meta.sh: YAZI_FLAVOR=%r, want %r" % (t, d.get("YAZI_FLAVOR"), "letterpress-" + t))
        if not os.path.isdir(os.path.join(FLAVORS, d.get("YAZI_FLAVOR", "") + ".yazi")):
            fail("%s: yazi flavor dir missing: dotfiles/.config/yazi/flavors/%s.yazi (bin/gen-yazi-flavors.py %s)" % (
                t, d.get("YAZI_FLAVOR"), t))
        if not os.path.isfile(os.path.join(HALLOY, "letterpress-%s.toml" % t)):
            fail("%s: Halloy theme missing: dotfiles/.config/halloy/themes/letterpress-%s.toml "
                 "(bin/gen-halloy-themes.py %s)" % (t, t, t))
        scheme = d.get("COLOR_SCHEME", "")
        if scheme not in GTK_FOR:
            fail("%s/meta.sh: COLOR_SCHEME=%r, want prefer-dark or prefer-light" % (t, scheme))
            continue
        schemes[t] = scheme
        if d.get("GTK_THEME_NAME") != GTK_FOR[scheme]:
            fail("%s/meta.sh: GTK_THEME_NAME=%r with %s, want %r" % (t, d.get("GTK_THEME_NAME"), scheme, GTK_FOR[scheme]))
        paper = colors[t].get("waybar.css", {}).get("base", "")
        if re.match(r"^#[0-9a-fA-F]{6}$", paper) and is_light(paper) != (scheme == "prefer-light"):
            fail("%s: the paper %s is %s but COLOR_SCHEME=%s; the generators derive the other way round" % (
                t, paper, "light" if is_light(paper) else "dark", scheme))
    for n, ts in sorted(names.items()):
        if len(ts) > 1:
            fail("MENU_NAME %r is used by %s (`dram theme %s` is ambiguous)" % (n, ", ".join(ts), n))
        if n in themes and ts != [n]:
            fail("MENU_NAME %r (%s) is another theme's dir id" % (n, ", ".join(ts)))
    # 6. one accent across the hand-written slots
    for t in themes:
        slots = dict(accents[t])
        a = slots.get("waybar @accent", "")
        if not re.match(r"^#[0-9a-f]{6}$", a):
            fail("%s/waybar.css: @define-color accent is %r, not #rrggbb" % (t, a))
            continue
        for slot, v in accents[t]:
            if v == a:
                continue
            if (t, slot) in EXCEPTIONS:
                continue
            fail("%s: %s = %r but waybar @accent = %s (one accent ink per theme; or list it in EXCEPTIONS)" % (t, slot, v, a))
    for (t, slot) in EXCEPTIONS:
        if t in themes and dict(accents[t]).get(slot, "") == dict(accents[t]).get("waybar @accent"):
            fail("EXCEPTIONS lists %s %s but it equals the accent now — drop the entry" % (t, slot))
    # 8. the id and the name the outputs carry
    titles = {}
    for t in themes:
        if not re.match(r"^[a-z0-9][a-z0-9-]*$", t):
            fail("%s: a theme id is lower-case letters, digits and hyphens" % t)
        if "waybar.css" not in filesets[t]:
            continue
        m = re.match(r"/\*\s*(.+?)\s+—", read(t, "waybar.css"))
        if not m:
            fail("%s/waybar.css: the first line does not name the theme (`/* <Name> — waybar palette ...`)" % t)
            continue
        titles.setdefault(m.group(1).lower(), []).append(t)
    for n, ts in sorted(titles.items()):
        if len(ts) > 1:
            fail("waybar.css names %s as %r (a copied theme keeps its source's name: rename it)" % (
                " and ".join(ts), n))
    # 9. contrast
    measured = check_contrast(themes, filesets, colors)
    # 10. the day and night pair
    pair = day_night_pair()
    if pair is None:
        fail("dotfiles/.local/bin/dram-theme-auto: cannot read DAY_THEME, NIGHT_THEME")
    else:
        for t, want in zip(pair, ("prefer-light", "prefer-dark")):
            if t not in themes:
                fail("dram-theme-auto follows %s, which is not a theme" % t)
            elif t in schemes and schemes[t] != want:
                fail("dram-theme-auto's %s theme %s is %s, want %s" % (
                    "day" if want == "prefer-light" else "night", t, schemes[t], want))
    if not FAILS:
        print("  %d themes, %d files each, one key set per file, %d unique names, %d accent exception(s), "
              "%d contrast pairs measured (%d waived)" % (
                  len(themes), len(ref), len(names), len(EXCEPTIONS), measured, len(CONTRAST_WAIVERS)))


def _parse_args():
    """argparse over the module docstring: usage line, description, hidden flags."""
    import argparse
    doc = (__doc__ or "").strip().splitlines()
    ap = argparse.ArgumentParser(
        prog=doc[0].split()[1], usage=doc[0][len("usage: "):],
        description="\n".join(doc[1:]).strip(), add_help=False,
        formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-h", "--help", action="help", help=argparse.SUPPRESS)
    ap.add_argument("--all", action="store_true", help=argparse.SUPPRESS)
    return ap.parse_args()


if __name__ == "__main__":
    args = _parse_args()
    main(args.all)
    for f in FAILS:
        print("  " + f)
    for w in WARNS:
        print("  warn: " + w)
    sys.exit(1 if FAILS else 0)
