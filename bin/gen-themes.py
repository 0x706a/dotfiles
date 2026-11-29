#!/usr/bin/env python3
"""usage: gen-themes.py [--check] [theme ...]

Runs every theme generator in order, then the schema check: the one command after a palette changes or a theme is added. A dev-time tool; commit what the generators write.

The order is the one docs/design/themes/generators.md gives:

    gen-rofi-themes.py     rofi.rasi
    gen-gtk-css.py         gtk.css, gtk3.css
    gen-kitty-tabs.py      the five tab-bar lines of kitty.conf
    gen-tui-themes.py      btop.theme, cava.theme
    gen-browser-css.py     browser.css
    gen-yazi-flavors.py    dotfiles/.config/yazi/flavors/letterpress-<t>.yazi/
    gen-halloy-themes.py   dotfiles/.config/halloy/themes/letterpress-<t>.toml
    gen-vscode-themes.py   the VSCodium themes; always without ids, so package.json
                           lists every theme, the new one included
    check-themes.py        the schema and the contrast floors; --all without --check,
                           so a theme git does not track yet is read too

Each step prints its command line, and a generator prints `wrote <path>` for each file
it changed. A step that fails stops the run.

  theme ...     theme dir ids under dotfiles/.config/themes (default: every theme)
  --check       pass --check to each generator: write nothing, list what is stale
                (what bin/check.sh §14 runs one by one)
  -h, --help    this text

exit: 0 every step passed · 1 a step failed · 2 bad usage
see: docs/design/themes/generators.md
"""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WITH_IDS = ("rofi-themes", "gtk-css", "kitty-tabs", "tui-themes", "browser-css",
            "yazi-flavors", "halloy-themes")


def run(argv):
    print("==> " + " ".join(["python3"] + [os.path.relpath(argv[0], ROOT)] + argv[1:]), flush=True)
    return subprocess.call([sys.executable, "-I"] + argv)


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
    flag = ["--check"] if args.check else []
    steps = [[os.path.join(ROOT, "bin", f"gen-{g}.py")] + flag + args.theme for g in WITH_IDS]
    steps.append([os.path.join(ROOT, "bin", "gen-vscode-themes.py")] + flag)
    steps.append([os.path.join(ROOT, "bin", "check-themes.py")] + ([] if args.check else ["--all"]))
    for argv in steps:
        if run(argv) != 0:
            print(f"gen-themes: {os.path.basename(argv[0])} failed; the steps after it did not run",
                  file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(_parse_args()))
