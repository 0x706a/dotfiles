{ config, lib, repo, wlib, ... }:

# desktop - a Windows PC with a screen: the Letterpress desktop (docs/design/README.md; its apps
# are packages/winget/desktop.txt). Dark paper, ink and the vermilion
# accent as a rule; the boot art with the PC's name in its corner as wallpaper, lock and sign-in
# screen (windows.pc; system/boot-screens/host-marks/); a clear sign-in, Arch's
# Adwaita pointer, no sounds; a quiet Start and Explorer, Start's pins declared by the roles
# (startPins); the masthead, a Zebar bar across the top of every monitor over an auto-hidden
# taskbar; the house fonts for every account; conhost in the scheme's colours. What lives
# inside the apps is look.ps1's (one line per app, and FancyZones' Letterpress layout, the
# tiling stand-in until GlazeWM), the tinted icons icons.ps1's, the "pj" seal
# account-picture.ps1's, and apply-live.ps1 shows it all on the signed-in desktop at once rather
# than at the next sign-in.
let
  # the theme the generator rendered (bin/gen-windows-look.py writes it beside the files)
  theme = lib.trim (builtins.readFile (repo + "/install/windows/letterpress/theme"));
in
{
  windows.role.desktop = {
    steps = {
      "account-picture.ps1" = { source = repo + "/install/windows/dram-windows/account-picture.ps1"; phase = "20"; };
      "look.ps1" = { source = repo + "/install/windows/dram-windows/look.ps1"; phase = "30"; };
      "icons.ps1" = { source = repo + "/install/windows/dram-windows/icons.ps1"; phase = "30"; };
    };
    # what the units and scripts read, staged under C:\ProgramData\dram: the generated look
    # (letterpress\, with the Zebar pack), the art, the seal, the fonts and cursors as pinned
    # (verified on the Mac or Arch before they are staged, and again here by sha256), and the
    # files Arch shares with Windows, byte for byte
    files = wlib.dir "letterpress" (repo + "/install/windows/letterpress")
      // wlib.dir "avatar" (repo + "/dotfiles/.local/share/dram/avatar")
      // wlib.fonts
      // wlib.cursors
      // {
        # the look on the signed-in desktop at once: converge.ps1 and dram.ps1 start it there
        # after the phases, whenever it is staged
        "apply-live.ps1".source = repo + "/install/windows/dram-windows/apply-live.ps1";
        # the boot art with this PC's name in the corner, for the wallpaper and lock-screen units
        # below; they compare only the path, so a picture changed at the same path stays cached
        "wallpaper.png".source = repo + "/system/boot-screens/host-marks/${config.windows.pc}/background.png";
        # the cursor units read the pin itself (roles and sums); GNOME's licence asks for the NOTICE
        "cursors/cursors.pin".source = repo + "/install/windows/cursors.pin";
        "cursors/NOTICE".source = repo + "/install/windows/cursors.notice";
        "letterpress-colors.css".source = repo + "/dotfiles/.config/themes/${theme}/browser.css";
        "librewolf/userChrome.css".source = repo + "/dotfiles/.librewolf/chrome/userChrome.css";
        "librewolf/librewolf.overrides.cfg".source = repo + "/dotfiles/.librewolf/librewolf.overrides.cfg";
        "thunderbird/userChrome.css".source = repo + "/dotfiles/.thunderbird-chrome/userChrome.css";
        "thunderbird/user.js.default".source = repo + "/dotfiles/.thunderbird-chrome/user.js.default";
        "vscodium/settings.json.default".source = repo + "/dotfiles/.config/VSCodium/User/settings.json.default";
        # FancyZones' Letterpress layout (two columns), which look.ps1 merges into its custom
        # layouts: the tiling stand-in until GlazeWM (decisions/log.md#d131, #d184)
        "fancyzones-layout.json".source = repo + "/install/windows/fancyzones-layout.json";
      };
    # Start's pins from this role, in Start's order after base's (the start-pins units below write
    # every role's; the links are those on cabin-win, 2026-10-19): the browser, mail, music and
    # the editor. Settings stays off the grid: Win+I, Win+X and Quick Settings reach it.
    startPins = [
      { link = ''%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\LibreWolf\LibreWolf.lnk''; }
      { link = ''%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\Thunderbird.lnk''; }
      { aumid = "SpotifyAB.SpotifyMusic_zpdnekdrzrea0!Spotify"; }
      { link = ''%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\Notepad++\Notepad++.lnk''; }
    ];
    registry = {
      no-widgets = {
        description = "no widgets board";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Dsh'';
        name = "AllowNewsAndInterests"; type = "Dword"; data = "0";
      };
      start-no-recent-apps = {
        description = "Start shows no recently added apps";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Explorer'';
        name = "HideRecentlyAddedApps"; type = "Dword"; data = "1";
      };
      # --- Start, the taskbar and Explorer, quiet. The four policies are the
      # Start CSP's, documented for Pro (key and values: Learn's Policy CSP - Start; Most used's
      # value name: StartMenu.admx's enum); explorer-quiet's values are the community's (verify in
      # Settings). The taskbar itself auto-hides under the masthead: apply-live.ps1. ---
      taskbar-taskview-policy = {
        description = "no Task View button, its Settings toggle locked (HideTaskViewButton)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Explorer'';
        name = "HideTaskViewButton"; type = "Dword"; data = "1";
      };
      start-no-recommended = {
        description = "Start shows no Recommended section (HideRecommendedSection)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Explorer'';
        name = "HideRecommendedSection"; type = "Dword"; data = "1";
      };
      start-no-sites = {
        description = "no personalised website recommendations in Start (HideRecommendedPersonalizedSites)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Explorer'';
        name = "HideRecommendedPersonalizedSites"; type = "Dword"; data = "1";
      };
      start-no-most-used = {
        description = "no Most used list in Start, its toggle locked (ShowOrHideMostUsedApps 2 = hide)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Explorer'';
        name = "ShowOrHideMostUsedApps"; type = "Dword"; data = "2";
      };
      # --- Start's pins, by policy: Configure Start Pins (StartMenu.admx, from 24H2 with
      # KB5062660; the Start CSP lists Pro). Each role names its pins (startPins, above and in the
      # other role files), and windows/lower.nix joins them in the host's role order into the one
      # line of JSON these two values carry; a host whose roles pin nothing gets neither.
      # applyOnce false: Start takes the list again at every sign-in, so a pin made by hand lasts
      # until the next one (docs/design/themes/windows-look.md#start). A sign-in on cabin-win (26H2)
      # showed them on 2026-10-19 ---
      start-pins = lib.mkIf (config.windows.startPinsJson != null) {
        description = "Start's pinned list is the build's (Configure Start Pins), taken again at every sign-in";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Explorer'';
        name = "ConfigureStartPins"; type = "Dword"; data = "1";
      };
      start-pins-json = lib.mkIf (config.windows.startPinsJson != null) {
        description = "the pins as one line of JSON: every role's startPins in the host's role order (an expandable string, as StartMenu.admx writes it)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\Explorer'';
        name = "ConfigureStartPinsJSON"; type = "ExpandString"; data = config.windows.startPinsJson;
      };
      lock-widgets-off = {
        description = "no widgets on the lock screen (Microsoft lists this policy for Insider builds; no-widgets already removes the board on released ones)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Dsh'';
        name = "DisableWidgetsOnLockScreen"; type = "Dword"; data = "1";
      };
      signin-clear = {
        description = "the sign-in screen shows the lock picture as it is, without the acrylic blur";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\System'';
        name = "DisableAcrylicBackgroundOnLogon"; type = "Dword"; data = "1";
      };
      startup-sound-off = {
        description = "no startup sound (policy)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'';
        name = "DisableStartupSound"; type = "Dword"; data = "1";
      };
      startup-sound-off-logonui = {
        description = "no startup sound (the sign-in screen's own switch)";
        key = ''HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Authentication\LogonUI\BootAnimation'';
        name = "DisableStartupSound"; type = "Dword"; data = "1";
      };
      zebar-autostart = {
        description = "Zebar starts at sign-in and opens the masthead (autostart.ps1 keeps the Zebar entry on)";
        key = ''HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run'';
        name = "Zebar"; type = "String"; data = ''"C:\Program Files\glzr.io\Zebar\zebar.exe" startup'';
        phase = "40";
        undo = "delete";
      };
    };
    script = {
      # --- the house fonts, for every account -------------------------------------------
      fonts-machine = {
        description = "the house fonts for every account (Windows Fonts folder + HKLM), pinned by install/windows/fonts.pin; one removed from the pin is removed here";
        elevated = true;
      };
      explorer-quiet = {
        description = "Explorer compact, its pane open to the current folder, no Gallery or Home node, no sync-provider ads, no recent or frequent items; End task on the taskbar's menu (for a hung game); no Snap bar at the top edge or Snap flyout on the maximize button, Alt+Tab shows windows only, clipboard history on (Win+V), Print opens the Snipping Tool, the drag tray off";
        elevated = false;
      };
      # --- the Letterpress look ----------------------------------------------------------
      letterpress-look = {
        description = "dark, matte, the accent from letterpress/accent.json on title bars, a quiet left taskbar and Start, no desktop icons, extensions shown, mouse without acceleration";
        elevated = false;
      };
      letterpress-wallpaper = {
        description = "the Letterpress art with the PC's name (rEFInd's background) on the desktop";
        elevated = false;
      };
      letterpress-lock-screen = {
        description = "the same art on the lock screen";
        elevated = true;
      };
      # the pointer Arch draws: GNOME's Adwaita cursors in GNOME's own Windows build, staged with
      # install/windows/cursors.pin (each line: the role, the URL, the sha256, =the file), which
      # both units read; Windows' smallest pointer size is 32 (Arch draws 24) and each .cur
      # carries a 32 px image, so it is drawn, not scaled. Applying a .theme file or picking a
      # pointer style in Settings rewrites the user's cursors; the next converge puts them back.
      # UNVERIFIED until cabin-win's first converge with them: "Scheme Source" 1 as the mark of a
      # user scheme (community-documented; the cursors apply either way), and an elevated
      # converge creating its own folder under %SystemRoot%\Cursors.
      cursors-machine = {
        description = "the Adwaita cursors (install/windows/cursors.pin, each checked against its sha256 again) in the Windows Cursors folder, Adwaita, with GNOME's licence NOTICE; one dropped from the pin is removed";
        elevated = true;
        package = "manual:adwaita-cursors";
      };
      pointer-adwaita = {
        description = "the user's Adwaita pointer scheme from those files, chosen (Windows Black's cursors for the four roles Adwaita has none for), and a 2 px text caret";
        elevated = false;
        package = "manual:adwaita-cursors";
        dependsOn = [ "cursors-machine" ];
      };
      sounds-off = {
        description = "the No Sounds scheme: every event silent (a feature update that adds events is caught here)";
        elevated = false;
      };
      conhost-letterpress = {
        description = "the classic console (anything outside Windows Terminal) in the scheme's colours, from letterpress/conhost.json";
        elevated = false;
      };
    };
  };
}
