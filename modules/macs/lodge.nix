{ ... }:

# lodge: the MacBook Pro (Apple M4 Pro, 48 GB) where I edit, check and release this repo
# (docs/platforms/macos/README.md). Its configuration is the hosts' command-line layer, kitty's
# settings and the themes, on macOS (modules/mac.nix, decisions/0030-mac-user-layer.md);
# bin/mac-switch.sh applies it once Nix is installed, and nothing else on the Mac reads this file.
#   isLaptop = true  -> facts.lua says so; lid.sh stays Linux's (modules/laptop.nix)
#   gpu = "none"     -> no driver environment (modules/gpu.nix)
{
  dram = {
    hostName = "lodge";
    user = "pj";
    roles = [ "dev" ];
    isLaptop = true;
    gpu = "none";
  };
}
