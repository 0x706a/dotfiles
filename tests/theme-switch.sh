#!/usr/bin/env bash
# usage: theme-switch.sh
#
# Test tier T0 for dram-theme's terminal half (docs/design/themes/switcher.md), any machine
# with bash and sed: a switch in a throwaway HOME repoints themes/current, writes bat's
# config, pins btop's three keys and links its theme, seeds yazi's theme.toml and names the
# flavor on both lines, adding them under [flavor] where they are missing, names the theme's
# Halloy file in Halloy's config.toml above its first section (and makes no config.toml
# that Halloy has not made), and leaves the files it edits in place. On the Mac it runs with Apple's bash 3.2 and BSD sed, and checks
# that a switch makes no GTK folder and that no name prints the list. Every command that
# reaches a running desktop (pkill, killall, setsid, hyprctl, gsettings, swaync-client,
# notify-send) is a stand-in. Changes nothing outside a temp dir. bin/check.sh runs it.
#
#   -h, --help    this text
#
# exit: 0 every check passed · 1 a check failed · 2 bad usage
# see: docs/design/themes/switcher.md, dotfiles/.local/bin/dram-theme

case "${1:-}" in
  "") ;;
  -h | --help)
    sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *)
    sed -n '2s/^# \{0,1\}//p' "$0" >&2
    exit 2
    ;;
esac

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
FAILS=0
ok() { echo "ok   $1"; }
bad() {
  echo "FAIL $1${2:+ — $2}"
  FAILS=$((FAILS + 1))
}
expect_eq() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "want '$3', got '$2'"; fi; }

# --- a HOME as Home Manager links it (modules/cli.nix), and the stand-ins ---------------
# The themes are a copy: on a host ~/.config/themes is the repo's folder, and a switch
# writes `current` inside it, so linking it here would switch the host's own theme.
H="$T/home"
mkdir -p "$H/.config/btop" "$H/.config/yazi" "$T/run" "$T/stub"
cp -R "$REPO/dotfiles/.config/themes" "$H/.config/themes"
rm -f "$H/.config/themes/current"
ln -s "$REPO/dotfiles/.config/btop/btop.conf.default" "$H/.config/btop/btop.conf.default"
ln -s "$REPO/dotfiles/.config/yazi/theme.toml.default" "$H/.config/yazi/theme.toml.default"
mkdir -p "$H/.config/halloy"
ln -s "$REPO/dotfiles/.config/halloy/themes" "$H/.config/halloy/themes"
HALLOY="$H/.config/halloy/config.toml"
for b in pkill killall setsid hyprctl gsettings swaync-client notify-send rofi codium-themes-install; do
  printf '#!/bin/sh\nexit 0\n' >"$T/stub/$b"
  chmod +x "$T/stub/$b"
done
# switch <args>: dram-theme under the PATH bash, as a host or the Mac runs it
switch() {
  HOME="$H" XDG_RUNTIME_DIR="$T/run" PATH="$T/stub:$PATH" bash "$REPO/dotfiles/.local/bin/dram-theme" "$@" \
    >"$T/out" 2>&1 </dev/null
  RC=$?
}
flavor() { sed -n "s/^$1 = \"\\(.*\\)\"$/\\1/p" "$H/.config/yazi/theme.toml"; }
meta() { sed -n "s/^$2=\"\\([^\"]*\\)\".*/\\1/p" "$REPO/dotfiles/.config/themes/$1/meta.sh" | head -1; }

# --- a first switch on a fresh HOME -----------------------------------------------------
switch washi
expect_eq "washi: exit 0" "$RC" 0
expect_eq "washi: current points at the theme" "$(readlink "$H/.config/themes/current")" \
  "$H/.config/themes/washi"
expect_eq "washi: bat's config names the theme's bat theme" "$(cat "$H/.config/bat/config" 2>/dev/null)" \
  "--theme=\"$(meta washi BAT_THEME)\""
expect_eq "washi: btop.conf is seeded, its three keys pinned" \
  "$(grep -cE '^(color_theme = "dram"|rounded_corners = false|theme_background = false)$' "$H/.config/btop/btop.conf")" 3
expect_eq "washi: btop's dram.theme links the current theme" "$(readlink "$H/.config/btop/themes/dram.theme")" \
  "$H/.config/themes/current/btop.theme"
expect_eq "washi: yazi's dark flavor" "$(flavor dark)" "$(meta washi YAZI_FLAVOR)"
expect_eq "washi: yazi's light flavor" "$(flavor light)" "$(meta washi YAZI_FLAVOR)"
expect_eq "washi: the last line names the switch" "$(tail -1 "$T/out")" "switched to $(meta washi MENU_NAME) (washi)"
expect_eq "washi: no Halloy config.toml is made" "$([ -e "$HALLOY" ] && echo made)" ""
expect_eq "washi: a switch by hand is recorded" "$(awk '{print $2}' "$T/run/dram-theme.hand" 2>/dev/null)" washi
DRAM_THEME_AUTO=1 switch nord
expect_eq "nord: the timer's switch is not recorded as one by hand" \
  "$(awk '{print $2}' "$T/run/dram-theme.hand" 2>/dev/null)" washi

# --- a second switch rewrites the same files in place -----------------------------------
ino() { ls -i "$1" | awk '{print $1}'; }
before="$(ino "$H/.config/yazi/theme.toml")"
switch nord
expect_eq "nord: exit 0" "$RC" 0
expect_eq "nord: yazi's dark flavor" "$(flavor dark)" "$(meta nord YAZI_FLAVOR)"
expect_eq "nord: theme.toml is edited in place, not replaced" "$(ino "$H/.config/yazi/theme.toml")" "$before"
expect_eq "nord: btop's keys are pinned once each" \
  "$(grep -cE '^(color_theme|rounded_corners|theme_background) *=' "$H/.config/btop/btop.conf")" 3

# --- a theme.toml without the two lines gets them under [flavor] ------------------------
printf '[mgr]\nshow_hidden = false\n\n[flavor]\n' >"$H/.config/yazi/theme.toml"
switch washi
expect_eq "missing lines: dark added" "$(flavor dark)" "$(meta washi YAZI_FLAVOR)"
expect_eq "missing lines: light added" "$(flavor light)" "$(meta washi YAZI_FLAVOR)"
expect_eq "missing lines: [mgr] kept" "$(grep -c '^show_hidden = false$' "$H/.config/yazi/theme.toml")" 1

# --- Halloy: the root theme key, above the first section --------------------------------
# a config.toml as Halloy writes it at its first start, with no theme key
printf '# Halloy config.\n\n[servers.liberachat]\nnickname = "x"\nchannels = ["#halloy"]\n' >"$HALLOY"
halloy_theme() { sed -n 's/^theme = "\(.*\)"$/\1/p' "$HALLOY"; }
switch washi
expect_eq "halloy: one theme line" "$(grep -c '^theme = ' "$HALLOY")" 1
expect_eq "halloy: it names the theme's file" "$(halloy_theme)" letterpress-washi
expect_eq "halloy: it stands above the first section" \
  "$(awk '/^theme = /{t=NR} /^\[/{if(!s)s=NR} END{print (t && t < s) ? "above" : "below"}' "$HALLOY")" above
expect_eq "halloy: the servers are kept" "$(grep -c '^nickname = "x"$' "$HALLOY")" 1
before="$(ino "$HALLOY")"
switch nord
expect_eq "halloy: a second switch rewrites the line" "$(halloy_theme)" letterpress-nord
expect_eq "halloy: still one theme line" "$(grep -c '^theme = ' "$HALLOY")" 1
expect_eq "halloy: config.toml is edited in place" "$(ino "$HALLOY")" "$before"
# a root theme array over several lines, and an array in a section that must survive
printf 'theme = [\n  "ferra",\n  "booberry",\n]\n\n[servers.x]\nchannels = [\n  "#a",\n]\n' >"$HALLOY"
switch washi
expect_eq "halloy: a multi-line theme value is replaced whole" "$(grep -c -e ferra -e booberry "$HALLOY")" 0
expect_eq "halloy: the section's array is kept" "$(grep -c -e '^  "#a",$' -e '^]$' "$HALLOY")" 2
expect_eq "halloy: the file starts with the theme line" "$(head -1 "$HALLOY")" 'theme = "letterpress-washi"'
rm -f "$HALLOY"

# --- dram-theme-auto: a twin picked by hand holds until the sun next rises or sets -------
# held <theme in the record> <minutes since the pick> <now, UTC>: Boston, where the sun
# set at 21:13 UTC on 2026-11-28 and rises at 11:50 UTC on 2026-11-29
held() {
  XDG_RUNTIME_DIR="$T/run" python3 - "$REPO/dotfiles/.local/bin/dram-theme-auto" "$@" <<'PY'
import datetime as dt, importlib.machinery, importlib.util, sys
loader = importlib.machinery.SourceFileLoader("auto", sys.argv[1])
auto = importlib.util.module_from_spec(importlib.util.spec_from_loader("auto", loader))
loader.exec_module(auto)
now = dt.datetime.fromisoformat(sys.argv[4])
with open(auto.HAND_MARK, "w") as f:
    f.write("%d %s\n" % ((now - dt.timedelta(minutes=int(sys.argv[3]))).timestamp(), sys.argv[2]))
print(auto.held_by_hand("washi-day", 42.36, -71.06, now))
PY
}
expect_eq "auto: washi-day picked at night holds through the night" "$(held washi-day 30 2026-11-29T03:00:00+00:00)" True
expect_eq "auto: a pick from before sunset does not hold" "$(held washi-day 420 2026-11-29T03:00:00+00:00)" False
expect_eq "auto: a record of another theme does not hold" "$(held nord 30 2026-11-29T03:00:00+00:00)" False
expect_eq "auto: a record over 36 hours old does not hold" "$(held washi-day 2200 2026-11-29T03:00:00+00:00)" False

# --- names it refuses -------------------------------------------------------------------
switch current
expect_eq "current: refused (exit 1)" "$RC" 1
switch no-such-theme
expect_eq "an unknown name: exit 1" "$RC" 1

# --- the Mac: no Linux desktop, so no GTK folder and no picker --------------------------
if [ "$(uname -s)" = Darwin ]; then
  expect_eq "Mac: bash is Apple's 3.2" "$(bash -c 'echo "${BASH_VERSINFO[0]}"')" 3
  expect_eq "Mac: no GTK folder made" "$([ -e "$H/.config/gtk-3.0" ] || [ -e "$H/.config/gtk-4.0" ] && echo made)" ""
  switch
  expect_eq "Mac: no name prints the list (exit 0)" "$RC" 0
  expect_eq "Mac: the list has every theme" "$(grep -c . "$T/out")" \
    "$(($(find "$REPO/dotfiles/.config/themes" -mindepth 1 -maxdepth 1 -type d | wc -l) + 1))"
fi

if [ "$FAILS" -eq 0 ]; then
  echo "theme-switch: all checks passed"
  exit 0
fi
echo "theme-switch: $FAILS check(s) failed"
exit 1
