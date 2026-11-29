# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT
{ config, pkgs, lib, dram, ... }:

# The Mac's user layer (decisions/0030-mac-user-layer.md, docs/platforms/macos/README.md):
# what a modules/macs/<host>.nix configuration adds on macOS to the command-line layer the
# hosts share (shell.nix, cli.nix, dev.nix), and the rules that keep the Mac's release
# tools on Apple's bash 3.2 and BSD tools. Nothing here applies on Linux.
#
#   kitty       the app is Homebrew's cask (packages/brew/Brewfile); the shared kitty.conf
#               is linked as common.conf under the Mac's own kitty.conf, which starts bash
#               through the wrapper dotfiles/.config/kitty/macos/bash
#   bash 5      kitty's shell alone, linked at ~/.local/libexec/dram/bash, on no PATH
#   yazi        the file manager, which the hosts take from pacman
#   fonts       Monaspace and the Nerd Font symbols, copied to ~/Library/Fonts/HomeManager
#   dram-theme  the terminal's half of a switch, with bash 3.2 and BSD sed
#
# needs:  Home Manager standalone on aarch64-darwin (flake.nix, macConfigs); nixpkgs'
#         bashInteractive, yazi-unwrapped, monaspace and nerd-fonts.symbols-only
# alone:  no: it adds to the shared modules and reads dram.* (modules/options.nix)
# here:   imported on every host by modules/default.nix; applies only where Nix runs on
#         macOS, through bin/mac-switch.sh
let
  inherit (dram) link;
  d = config.dram;
  # roles whose Home Manager side needs a Linux desktop or systemd user units
  linuxRoles = [ "desktop" "gaming" "creator" "recording" "ml" ];
  # A second bash or GNU's tools on PATH would quietly take Apple's place under every
  # script in bin/ whose shebang asks env for bash, bin/check.sh and bin/release.sh among them.
  offPath = [ "bash" "bash-interactive" "coreutils" "coreutils-full" "findutils" "gnused" "gnugrep" "gawk" "diffutils" ];
  onPath = lib.filter (p: lib.elem (lib.getName p) offPath) config.home.packages;
  # yazi itself, as the hosts take it from pacman: nixpkgs' wrapper would put its archivers
  # and thumbnailers on yazi's PATH, 7-Zip among them, which the register forbids (7zip)
  yazi = pkgs.yazi-unwrapped;
in
{
  config = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    assertions = [
      { assertion = !(lib.any (r: lib.elem r linuxRoles) d.roles);
        message = "a Mac takes none of the roles ${toString linuxRoles}: their Home Manager side is Linux's (modules/macs/${d.hostName}.nix)"; }
      { assertion = !d.backup.enable;
        message = "dram.backup.enable runs borgmatic under systemd, which a Mac lacks (modules/macs/${d.hostName}.nix)"; }
      { assertion = onPath == [ ];
        message = "the Mac's home.packages carries ${toString (map lib.getName onPath)}, which would replace Apple's bash 3.2 or BSD tools on PATH (modules/mac.nix)"; }
    ];

    # bash 5 is kitty's shell and nobody else's. Home Manager would put bashInteractive in
    # home.packages, and so on PATH; null keeps it out, and the link below is on no PATH.
    programs.bash.package = null;
    home.file.".local/libexec/dram/bash".source = "${pkgs.bashInteractive}/bin/bash";
    # A macOS update puts Apple's /etc/zshrc and /etc/bashrc back and drops the Nix
    # installer's hook from them (NixOS/nix#3616), so bash sources Nix's profile itself.
    programs.bash.bashrcExtra = ''
      if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
      fi
    '';

    # kitty reads ~/.config/kitty/kitty.conf: the Mac's own, which includes the shared file
    # by the name common.conf; tab_bar.py and grain.png are the shared ones by name
    xdg.configFile = {
      "kitty/kitty.conf".source = link ".config/kitty/macos/kitty.conf";
      "kitty/common.conf".source = link ".config/kitty/kitty.conf";
      "kitty/tab_bar.py".source = link ".config/kitty/tab_bar.py";
      "kitty/grain.png".source = link ".config/kitty/grain.png";
      "kitty/bash".source = link ".config/kitty/macos/bash";
    };

    # What the hosts take from pacman and the Mac lacks: yazi, whose settings and flavors
    # cli.nix links, and the two font families kitty.conf names. Home Manager copies the
    # fonts of home.packages into ~/Library/Fonts/HomeManager on a switch that changes
    # them: macOS does not read a linked font.
    home.packages = [ yazi pkgs.monaspace pkgs.nerd-fonts.symbols-only ];

    # No app comes from Nix (kitty is Homebrew's cask), so nothing asks for App Management.
    targets.darwin.copyApps.enable = false;

    home.file.".local/bin/dram-theme".source = link ".local/bin/dram-theme";
  };
}
