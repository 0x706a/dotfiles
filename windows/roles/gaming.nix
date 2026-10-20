{ ... }:

# gaming - cabin-win's launchers (packages/winget/gaming.txt; the rulings from
# decisions/log.md#d92 to #d103): the ones
# winget installs come from the list; these three need a Script unit. Nothing starts at sign-in
# (autostart.ps1); emulation stays on Arch (decisions/log.md#d62). Game Bar stays, without its
# background recording (game-bar-no-dvr).
{
  windows.role.gaming = {
    # Start's pins from this role (the desktop role's start-pins units write every role's; the
    # links are those on cabin-win, 2026-10-19): Steam and Battle.net, WowUp for World of
    # Warcraft's add-ons and Prism Launcher for Minecraft
    startPins = [
      { link = ''%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\Steam\Steam.lnk''; }
      { link = ''%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\Battle.net\Battle.net.lnk''; }
      { link = ''%APPDATA%\Microsoft\Windows\Start Menu\Programs\WowUp.lnk''; }
      { link = ''%APPDATA%\Microsoft\Windows\Start Menu\Programs\Prism Launcher.lnk''; }
    ];
    script = {
      # --- apps: game launchers ---
      battle-net = {
        description = "Battle.net (its package needs an install location, which WinGetPackage cannot pass)";
        elevated = true;
        phase = "30";
        package = "manual:battle.net";
      };
      ubisoft-connect = {
        description = "Ubisoft Connect (accepted with a flag, 2026-10-12): Ubisoft replaces its installer in place, so winget's pinned hash goes stale; its own installer, Ubisoft-signed, silent";
        elevated = true;
        phase = "30";
        package = "manual:ubisoft-connect";
      };
      jagex-launcher = {
        description = "Jagex Launcher (waived; not in winget; its signed installer needs clicks, so it opens on the signed-in desktop)";
        elevated = true;
        phase = "30";
        package = "manual:jagex-launcher";
      };
      # --- Game Bar stays for Win+G and the Xbox sign-in games use; its background recording,
      # a frame-time cost in every game, goes (the NVIDIA App and OBS record when asked) ---
      game-bar-no-dvr = {
        description = "Game Bar's background recording off: no game capture, no record-what-happened buffer, Game DVR off in the game config store; Game Bar itself stays";
        elevated = false;
      };
    };
  };
}
