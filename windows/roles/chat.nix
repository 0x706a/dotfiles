{ ... }:

# chat - voice and IRC (packages/winget/chat.txt; decisions/log.md#d45): no settings of its own
# but Start's pins; what lives inside the apps is look.ps1's.
{
  windows.role.chat = {
    # Start's pins from this role (the desktop role's start-pins units write every role's; the
    # links are those on cabin-win, 2026-10-19): Discord through Vesktop, and Mumble
    startPins = [
      { link = ''%APPDATA%\Microsoft\Windows\Start Menu\Programs\Vesktop.lnk''; }
      { link = ''%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\Mumble\Mumble.lnk''; }
    ];
  };
}
