{ ... }:

# office - documents, notes, money, books (packages/winget/office.txt): no settings of its own
# but Start's pins; the CLI half runs in the WSL clones (decisions/log.md#d141).
{
  windows.role.office = {
    # Start's pins from this role (the desktop role's start-pins units write every role's; the
    # links are those on cabin-win, 2026-10-19): LibreOffice's Start Center, which opens each of
    # its apps, and Zettlr for the Markdown vault
    startPins = [
      { link = ''%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\LibreOffice\LibreOffice.lnk''; }
      { link = ''%APPDATA%\Microsoft\Windows\Start Menu\Programs\Zettlr.lnk''; }
    ];
  };
}
