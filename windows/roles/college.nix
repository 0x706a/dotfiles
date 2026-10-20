{ ... }:

# college - coursework, citations and lab tools (packages/winget/college.txt): no settings of its
# own but Start's pin.
{
  windows.role.college = {
    # Start's pins from this role (the desktop role's start-pins units write every role's; the
    # link is the one on cabin-win, 2026-10-19): Zotero, for citations and the PDFs of reports
    startPins = [
      { link = ''%ALLUSERSPROFILE%\Microsoft\Windows\Start Menu\Programs\Zotero.lnk''; }
    ];
  };
}
