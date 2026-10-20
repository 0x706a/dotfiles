{ ... }:

# What a packages/winget line cannot say (decisions/0020): a package's unit id and description,
# a pinned version, the context it installs in, and how a manual: name no unit installs gets
# there. A listed winget: or msstore: name without an entry here still renders - its unit id
# is made from the package id, its description is the id, a winget package installs
# machine-wide (elevated) and a Store app in pj's context - so a name added to a role's list
# needs nothing here to be installed. An entry for a name no list has fails the render.
{
  windows.packages = {
    # --- base ---
    "winget:Microsoft.PowerShell" = { id = "powershell-7"; description = "PowerShell 7"; };
    "winget:Starship.Starship" = { id = "starship"; description = "starship, the prompt Arch uses (ISC)"; };
    "winget:WireGuard.WireGuard" = { id = "wireguard"; description = "WireGuard"; };
    "winget:Proton.ProtonPass" = { id = "proton-pass"; description = "Proton Pass"; };
    "winget:restic.restic" = { id = "restic"; description = "restic (Windows' backup tool, borg's twin: a portable binary on PATH; by hand to eva until the NAS, then a scheduled task; decisions/0014)"; };
    # the CLI staples of modules/shell.nix, wired by shell\profile.ps1 (decisions/log.md#d168)
    "winget:eza-community.eza" = { id = "eza"; description = "eza (ls, ll, la and tree)"; };
    "winget:sharkdp.bat" = { id = "bat"; description = "bat (cat with syntax colours; winget brings the VC++ runtime it needs)"; };
    "winget:sharkdp.fd" = { id = "fd"; description = "fd (find; fzf's file lists)"; };
    "winget:BurntSushi.ripgrep.MSVC" = { id = "ripgrep"; description = "ripgrep (rg)"; };
    "winget:junegunn.fzf" = { id = "fzf"; description = "fzf (Ctrl-T, Alt-C and Ctrl-R through PSFzf; zi)"; };
    "winget:ajeetdsouza.zoxide" = { id = "zoxide"; description = "zoxide (z and zi)"; };
    "winget:bootandy.dust" = { id = "dust"; description = "dust (du as a tree)"; };
    "manual:psfzf".byHand = "nothing by hand: PSFzf 2.7.12 is pinned by sha256 in install/windows/modules.pin, staged as modules\\PSFzf.2.7.12.nupkg and expanded into psmodules\\ by look.ps1";

    # --- chat, as on every build (Mumble, Halloy for IRC; TeamSpeak under a waiver) ---
    "winget:Mumble.Mumble.Client" = { id = "mumble"; description = "Mumble (voice)"; };
    "winget:squidowl.halloy" = { id = "halloy"; description = "Halloy (IRC)"; };
    "winget:TeamSpeakSystems.TeamSpeakClient" = { id = "teamspeak"; description = "TeamSpeak 3 (proprietary, waived)"; };
    "winget:Vencord.Vesktop" = { id = "vesktop"; description = "Vesktop (Discord)"; };

    # --- creator ---
    "winget:OBSProject.OBSStudio" = { id = "obs-studio"; description = "OBS Studio"; };
    "winget:MediaArea.MediaInfo.GUI" = { id = "mediainfo"; description = "MediaInfo (a take's tracks and codecs; the GUI build, as mediainfo on Arch)"; };

    # --- desktop ---
    "winget:LibreWolf.LibreWolf" = { id = "librewolf"; description = "LibreWolf"; };
    "winget:Mozilla.Thunderbird" = { id = "thunderbird"; description = "Thunderbird"; };
    "winget:Proton.ProtonMailBridge" = { id = "proton-mail-bridge"; description = "Proton Mail Bridge"; };
    # the Store build: winget's own Spotify installer refuses to run elevated
    "msstore:9NCBCSZSJRSB" = { id = "spotify"; description = "Spotify (Microsoft Store source)"; };
    "winget:LocalSend.LocalSend" = { id = "localsend"; description = "LocalSend"; };
    "winget:Microsoft.PowerToys" = { id = "powertoys"; description = "PowerToys"; };
    "winget:Notepad++.Notepad++" = { id = "notepad-plus-plus"; description = "Notepad++"; };
    "winget:VideoLAN.VLC" = { id = "vlc"; description = "VLC"; };
    "winget:nomacs.nomacs" = { id = "nomacs"; description = "nomacs (image viewer)"; };
    "winget:WinDirStat.WinDirStat" = { id = "windirstat"; description = "WinDirStat (disk usage)"; };
    "winget:Transmission.Transmission" = { id = "transmission"; description = "Transmission (torrents; qBittorrent swapped out 2026-10-12)"; };
    # the masthead: Zebar (GPL-3.0, glzr.io; WebView2 widgets, nothing injected) draws
    # letterpress\zebar (bin/gen-windows-look.py; look.ps1 puts it in %USERPROFILE%\.glzr\zebar)
    # and reserves the top edge; Windows' taskbar auto-hides at the bottom (apply-live.ps1, which
    # also starts the bar on the desktop now). Pinned: masthead.js speaks 3.3.1's IPC, so a bump
    # re-checks it; a later Zebar is put back (its MSI allows downgrades). No GlazeWM, so no
    # workspace numeral: it is held for its IPC (glzr-io/glazewm#1443).
    "winget:glzr-io.zebar" = { id = "zebar"; description = "Zebar 3.3.1, the masthead's bar (a machine-wide MSI)"; version = "3.3.1"; };
    "winget:emoacht.Monitorian" = { id = "monitorian"; description = "Monitorian (brightness over DDC/CI for the monitors, as brightnessctl; its MSI comes zipped)"; };

    # --- dev ---
    "winget:VSCodium.VSCodium" = { id = "vscodium"; description = "VSCodium"; };
    "winget:Bruno.Bruno" = { id = "bruno"; description = "Bruno (API client, Postman's swap: collections as files in a repo, no account; its paid tiers are a closed add-on, not installed)"; };

    # --- wsl: WSL itself, pinned (the GitHub release through winget; the Store channel is off by
    # default since 3.0.3), and the Arch image the wsl-distro-present unit holds (decisions/0021) ---
    "winget:Microsoft.WSL" = { id = "microsoft-wsl"; version = "3.0.3.0"; description = "WSL 3.0.3 (MIT; the GitHub release through winget, pinned: a bump here is the update)"; };
    "manual:archlinux-wsl" = { description = "the official Arch image as the clone <pc>-wsl (install/windows/wsl-image.pin; wsl.ps1 builds it once, the unit keeps it)"; };

    # --- gaming ---
    "winget:Valve.Steam" = { id = "steam"; description = "Steam"; };
    "winget:EpicGames.EpicGamesLauncher" = { id = "epic-games"; description = "Epic Games Launcher"; };
    "winget:ElectronicArts.EADesktop" = { id = "ea-app"; description = "EA app"; };
    "winget:HypixelStudios.Hytale" = { id = "hytale"; description = "Hytale Launcher"; };
    "winget:RuneLite.RuneLite" = { id = "runelite"; description = "RuneLite"; };
    "winget:PrismLauncher.PrismLauncher" = { id = "prismlauncher"; description = "Prism Launcher (Minecraft; a per-user installer, as Anki's is)"; };
    "winget:WowUp.Wowup" = { id = "wowup"; description = "WowUp (World of Warcraft add-ons from Wago Addons, WoWInterface, GitHub and tukui.org; a per-user installer)"; };
    "winget:Playnite.Playnite" = { id = "playnite"; description = "Playnite (one library over the launchers; a per-user installer, as Prism Launcher's is; a trial)"; };
    # the ubisoft-connect unit runs Ubisoft's own installer; winget then lists the app under
    # its own id, which dram harvest would call undeclared
    "manual:ubisoft-connect".claims = [ "Ubisoft.Connect" ];
    # a game with a kernel anti-cheat, waived by name (WARDOGS left for its Hong Kong one, D207)
    "manual:helldivers-2".byHand = "through Steam; nProtect GameGuard, its kernel anti-cheat, comes in the game's own folder and runs only while the game does (waived: decisions/log.md#d208)";

    # --- office and college: the work and finance profiles' GUI half
    # (docs/platforms/windows/renderer.md), each the project Arch installs (its register row the Arch row's twin); winget
    # picks each installer's scope (Anki's is per user, as Halloy's is); LibreOffice comes from
    # winget's one channel, the newer line, where Arch keeps still ---
    "winget:calibre.calibre" = { id = "calibre"; description = "calibre"; };
    "winget:TheDocumentFoundation.LibreOffice" = { id = "libreoffice"; description = "LibreOffice (documents)"; };
    "winget:Zettlr.Zettlr" = { id = "zettlr"; description = "Zettlr (the Markdown vault; pandoc, for its exports, comes with it)"; };
    "winget:simonmichael.hledger" = { id = "hledger"; description = "hledger, hledger-ui and hledger-web (the finance journal; a portable zip, on PATH)"; };
    "winget:PDFArranger.PDFArranger" = { id = "pdf-arranger"; description = "PDF Arranger (merge, split, rotate and reorder pages)"; };
    "winget:QPDF.QPDF" = { id = "qpdf"; description = "QPDF (a PDF's structure, encryption and repair, on the command line)"; };
    "winget:KiCad.KiCad" = { id = "kicad"; description = "KiCad (schematics and boards, with its libraries; pass-flag: decisions/log.md#d139)"; };
    "winget:GNU.Octave" = { id = "octave"; description = "GNU Octave (MATLAB-compatible maths)"; };
    "winget:Typst.Typst" = { id = "typst"; description = "Typst (reports; a portable binary, on PATH)"; };
    "winget:JGraph.Draw" = { id = "drawio"; description = "draw.io (diagrams)"; };
    "winget:Xournal++.Xournal++" = { id = "xournalpp"; description = "Xournal++ (handwritten notes, PDF annotation)"; };
    "winget:Anki.Anki" = { id = "anki"; description = "Anki (flash cards)"; };
    "winget:ArduinoSA.CLI" = { id = "arduino-cli"; description = "Arduino CLI (microcontrollers; each board's toolchain comes with its core)"; };
    "winget:DigitalScholar.Zotero" = { id = "zotero"; description = "Zotero (citations, and PDF annotation in its reader; on Windows first, Arch's [dram] package to follow)"; };

    # --- sysadmin: network, serial consoles and boot sticks (npcap and a current nmap need their
    # installers' clicks: neither is installed, decisions/log.md#d110) ---
    "winget:WiresharkFoundation.Wireshark" = { id = "wireshark"; description = "Wireshark"; };
    "winget:OpenVPNTechnologies.OpenVPN" = { id = "openvpn"; description = "OpenVPN (the community client and GUI)"; };
    "winget:PuTTY.PuTTY" = { id = "putty"; description = "PuTTY (serial consoles; ssh itself is Windows' own OpenSSH)"; };
    "winget:Rufus.Rufus" = { id = "rufus"; description = "Rufus (boot sticks; Ventoy fails Origin)"; };
    "winget:WinSCP.WinSCP" = { id = "winscp"; description = "WinSCP (SFTP and SCP with a window, as Thunar's gvfs mounts; look.ps1 turns its update check and usage statistics off)"; };
    "winget:CrystalDewWorld.CrystalDiskInfo" = { id = "crystaldiskinfo"; description = "CrystalDiskInfo (the disks' SMART data, as smartmontools; the plain edition, without the bundled offer)"; };

    # --- re-lab (thermos): the native half beside the clone's tools ---
    "winget:WerWolv.ImHex" = { id = "imhex"; description = "ImHex (the hex editor, as imhex-bin on Arch)"; };
    "winget:akeo.ie.Zadig" = { id = "zadig"; description = "Zadig (WinUSB for the analyzers and programmers usbipd hands to the clone; a portable exe)"; };
    "winget:Sigrok.PulseView" = { id = "pulseview"; description = "PulseView 0.4.2 (waveforms; the last release, 2020; sigrok-cli stays in the clone)"; };

    # --- cabin-win: the case's temperature panel (Antec Flux Pro, USB 2022:0522; pkgbuilds/dram-case-display/README.md) ---
    "winget:namazso.PawnIO" = { id = "pawnio"; description = "PawnIO (the driver that lets LibreHardwareMonitor read the CPU temperature; pass-flag, 2026-10-12)"; };
    "manual:nvidia-app".byHand = "by hand from nvidia.com (not in winget); the driver itself comes from Windows Update (decisions/log.md#d102)";
  };
}
