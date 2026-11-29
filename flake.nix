# The Home Manager flake: one homeConfigurations."<user>@<host>" per file in modules/hosts/
# (the Arch hosts, applied by `dram switch`) and modules/macs/ (the Mac, applied by
# bin/mac-switch.sh), each built from the shared modules/; then checks (every host's build
# and the lint hooks), formatter and devShells. See modules/README.md, docs/glossary.md.
{
  description = "pj's dram: Home Manager for the Arch hosts and the Mac";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Secrets scaffold (modules/secrets.nix, docs/security/identity/secrets.md). Inert until a host
    # sets dram.secrets.enable; the module is imported on every host so the
    # option set is identical everywhere.
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Lint hooks (statix, deadnix, shellcheck) as `checks.<system>.pre-commit`
    # and the devShell's git hook (decisions/0006-flake-layout.md).
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, sops-nix, git-hooks, ... }:
    let
      inherit (nixpkgs) lib;

      # The hosts run x86_64 Arch; the Mac (aarch64-darwin) evaluates, formats,
      # runs the hooks and builds its own user layer (macConfigs below). `forAll`
      # gives every per-system output (checks / formatter / devShells) the same two keys.
      hostSystem = "x86_64-linux";
      macSystem = "aarch64-darwin";
      systems = [ hostSystem macSystem ];
      forAll = lib.genAttrs systems;

      # the same instance `formatter`/`devShells` use for this system; no `config`
      # is needed (nothing unfree, ADR 0006 §2) — switch back to `import nixpkgs
      # { system = …; config = …; }` if that ever changes
      pkgs = nixpkgs.legacyPackages.${hostSystem};

      # One host = one file in modules/hosts/. The file only sets the `dram.*`
      # flags (bin/check.sh §11 names the ones every host sets); modules/default.nix
      # turns them into config (decisions/0004-module-split.md). Adding a host is
      # adding that file — nothing here changes (decisions/0006-flake-layout.md).
      hosts = map (lib.removeSuffix ".nix") (builtins.attrNames (lib.filterAttrs
        (name: type: type == "regular" && lib.hasSuffix ".nix" name)
        (builtins.readDir ./modules/hosts)));

      mkHost = host:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [ sops-nix.homeManagerModules.sops ./modules (./modules/hosts + "/${host}.nix") ];
        };

      configs = lib.genAttrs hosts mkHost; # host name -> its Home Manager configuration

      # The Macs: one file in modules/macs/ each, Home Manager standalone for aarch64-darwin
      # from the same modules (decisions/0030-mac-user-layer.md). Not in modules/hosts/,
      # which every Arch script reads as an Arch host (install/lib/roles.sh, bin/release.sh,
      # bin/push-host.sh, bin/check.sh §2 and §11). bin/mac-switch.sh applies one.
      macs = map (lib.removeSuffix ".nix") (builtins.attrNames (lib.filterAttrs
        (name: type: type == "regular" && lib.hasSuffix ".nix" name)
        (builtins.readDir ./modules/macs)));

      mkMac = host:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${macSystem};
          modules = [ sops-nix.homeManagerModules.sops ./modules (./modules/macs + "/${host}.nix") ];
        };

      macConfigs = lib.genAttrs macs mkMac;

      homeChecks = lib.mapAttrs' (h: c: lib.nameValuePair "home-${h}" c.activationPackage);

      # statix + deadnix on *.nix, shellcheck on every bash script, with the same
      # exclusions as bin/check.sh §4 and treefmt.toml: the vendored recipes, harvested
      # machine state, vendored theme dirs. nixfmt/shfmt/stylua are NOT hooks yet:
      # the shell scripts are shfmt-clean (bin/check.sh §4 enforces it) but *.nix
      # and the Lua files are not formatted (treefmt.toml says so) and formatting them is a
      # commit of its own. shellcheck runs at the same severity as check.sh §4.
      preCommit = system:
        git-hooks.lib.${system}.run {
          src = ./.;
          hooks = {
            statix.enable = true;    # lints disabled in statix.toml
            deadnix.enable = true;
            shellcheck = {
              enable = true;
              args = [ "-S" "warning" "-s" "bash" ];
              # identify tags *.sh as `shell` only (the shebang is read just for
              # extensionless executables, which get shell+bash), so `bash` matched
              # 11 scripts and skipped every *.sh; `shell` covers both, -s bash keeps
              # the dialect. Excluded: vendored PKGBUILDs (reviewed sources, not our
              # scripts — pkgbuilds/README.md) and the sourced themes/*/meta.sh fragments.
              types = [ "shell" ];
              excludes = [ "^pkgbuilds/" "^dotfiles/\\.config/themes/[^/]+/meta\\.sh$" ];
            };
          };
          excludes = [ "^inventory/" "^system/boot-screens/plymouth-catppuccin/" "^system/boot-screens/refind-catppuccin/" ];
        };
    in {
      # Apply with the helper:  dram switch
      #   == home-manager switch --flake ~/git/dotfiles#<user>@<hostname> \
      #        --extra-experimental-features 'nix-command flakes' -b bak-<stamp>
      #
      # Never run bare `home-manager switch`. It ignores the flake and reads
      # ~/.config/home-manager/home.nix, which once applied a near-empty config
      # and tore down every dotfile symlink. dram switch resolves the host for
      # you from /etc/hostname, so there is no wrong-host footgun either.
      # named <user>@<host> from each host's dram.user (pj, or ranger on the travel laptop).
      # The Mac's is pj@lodge, applied with bin/mac-switch.sh, never dram switch.
      homeConfigurations = lib.mapAttrs' (h: c: lib.nameValuePair "${c.config.dram.user}@${h}" c)
        (configs // macConfigs);

      # `nix flake check` instantiates EVERY host's module tree (home-<host>), so
      # a typo in one host's file surfaces on any machine, plus the lint hooks
      # (pre-commit) for the system it runs on; the Macs' homes are checks of aarch64-darwin
      # (home-lodge). CI runs it --all-systems --no-build.
      checks = forAll (system:
        { pre-commit = preCommit system; }
        // lib.optionalAttrs (system == hostSystem) (homeChecks configs)
        // lib.optionalAttrs (system == macSystem) (homeChecks macConfigs));

      # `nix fmt` -> treefmt preconfigured with nixfmt (nixpkgs' nixfmt-tree).
      # It formats *.nix only; `treefmt` (pacman) reads treefmt.toml and also
      # runs shfmt + stylua. Nothing is formatted automatically: run it by hand.
      formatter = forAll (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);

      # `nix develop`: the lint tools on PATH and the pre-commit hook installed
      # into .git (it writes .pre-commit-config.yaml, gitignored).
      devShells = forAll (system:
        let pc = preCommit system;
        in {
          default = nixpkgs.legacyPackages.${system}.mkShellNoCC {
            inherit (pc) shellHook;
            packages = pc.enabledPackages;
          };
        });
    };
}
