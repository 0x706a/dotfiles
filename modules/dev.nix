{ config, pkgs, lib, dram, ... }:

# Developer tooling: git (SSH-signed commits), delta, lazygit, direnv, ripgrep,
# the homelab CLI kit, and the per-host ssh-agent.
let
  # The SSH keys on my YubiKeys (keys/ssh.pub, decisions/0019): the lines
  # that start with a security-key type (bin/check.sh 18 allows no others).
  yubikeySsh = lib.filter (lib.hasPrefix "sk-")
    (lib.splitString "\n" (builtins.readFile ../keys/ssh.pub));
  # the address commits carry (the same as the Mac's), never a personal mailbox
  email = "github.project@pseudoaddress.com";
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
in
{
  home.packages =
    # homelab CLI kit — pure CLI, pinned by flake.lock (ADR 0003); the sysadmin role
    # (decisions/0009). jq is pacman's (packages/base.txt): systemd user units see /usr/bin only
    lib.optionals (lib.elem "sysadmin" config.dram.roles) (with pkgs; [
      kubectl kubernetes-helm k9s kubectx talosctl
      yq-go sops age step-cli
      opentofu lazydocker kind ansible
    ])
    # mkcert: dev TLS CA; the CA itself lives in ~/.local/share/mkcert and is
    # tool-independent (replaces the pacman copy on lantern, 2026-10-07)
    ++ [ pkgs.mkcert ];

  # ---- git / dev ------------------------------------------------------------
  # Commits are SSH-signed. Once keys/ssh.pub lists a YubiKey, the signing key is the
  # one on the YubiKey (a touch per commit) through the handle `dram yubikey ssh`
  # links as ~/.ssh/id_ed25519_sk on each host (docs/security/identity/yubikeys.md); until then it is
  # the host's own ed25519 key (`ssh-keygen -t ed25519 -C "<user>@$(hostname)"` on a
  # new box BEFORE the first commit). Register the public keys on GitHub as both
  # authentication and signing keys when the repo is pushed. The pinned HM rev
  # names this block `settings`, not `extraConfig`. The Mac signs with its own software
  # key: it must never have a ~/.ssh/id_ed25519_sk, which would become a default identity
  # of every ssh it runs, and Apple's ssh-keygen cannot use a security key anyway
  # (docs/platforms/macos/README.md).
  programs.git = {
    enable = true;
    signing = {
      format = "ssh";
      key = if isDarwin then "~/.ssh/id_ed25519.pub"
        else if yubikeySsh != [ ] then "~/.ssh/id_ed25519_sk.pub" else "~/.ssh/id_ed25519.pub";
      signByDefault = true;
    };
    settings = {
      user = { name = "Patrick Jordan"; inherit email; };
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      push.followTags = true;
      rerere.enabled = true;
      diff.algorithm = "histogram";
      diff.colorMoved = "default";
      merge.conflictStyle = "zdiff3";
      commit.verbose = true;
      branch.sort = "-committerdate";
      column.ui = "auto";
      fetch.prune = true;
      rebase = { autoStash = true; autoSquash = true; updateRefs = true; };
      core.editor = "vim";
      gpg.ssh.allowedSignersFile = "~/.config/git/allowed_signers";  # lets `git log --show-signature` verify my own commits
    };
    # written to ~/.config/git/ignore by HM (no tracked dotfile for this)
    ignores = [
      ".direnv/" "result" "result-*" ".envrc.local"
      "__pycache__/" "*.pyc" ".DS_Store"
    ];
  };
  # Public keys only: the hosts' own keys (their private halves never leave the host)
  # and the YubiKeys' (keys/ssh.pub; the private halves never leave the YubiKey).
  # The Mac's key, on the Mac for now: listing it on the hosts as well changes their file.
  xdg.configFile."git/allowed_signers".text = ''
    ${email} ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPN/0O3XM0ycGNv6du9Xx1CETOT0kwDdgPX2INFV+sQn pj@cabin
    ${email} ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID6VrO+UM/LHVuxHCC+966sqLZmrVu0oUdMp0nIe/yMD pj@lantern
  '' + lib.concatMapStrings (l: "${email} ${l}\n") yubikeySsh
  + lib.optionalString isDarwin ''
    ${email} ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINqDp70OIqi2pGvy3KEJf/zlAwCZu2+VZ7YsbYgXVSN5 pj@lodge
  '';

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = { navigate = true; line-numbers = true; };
  };
  programs.lazygit = {
    enable = true;
    shellWrapperName = "lg";
    settings.git.paging = { colorArg = "always"; pager = "delta --dark --paging=never"; };
  };
  programs.direnv = { enable = true; nix-direnv.enable = true; silent = true; };
  programs.ripgrep = { enable = true; arguments = [ "--smart-case" "--hidden" "--glob=!.git/*" ]; };

  home.sessionVariables = {
    # homelab: every host keeps the cluster configs at the same paths (not tracked: secrets)
    KUBECONFIG  = "${config.home.homeDirectory}/.kube/config";
    TALOSCONFIG = "${config.home.homeDirectory}/.talos/config";
  };

  # One ssh-agent per host, managed (lantern had a hand-made socket; cabin none), except
  # the Mac, which keeps Apple's own, which launchd starts, and its Keychain
  # (docs/platforms/macos/README.md).
  services.ssh-agent.enable = !isDarwin;

  # re-lab role: the per-user tools (uv tools, Ghidra extensions), docs/toolchain/profiles/re-lab.md
  home.file.".local/bin/re-lab-tools" = lib.mkIf (lib.elem "re-lab" config.dram.roles) {
    source = dram.link ".local/bin/re-lab-tools";
  };

  # dev role: Open Remote-SSH (jeanp413, MIT, Open VSX — accepted 2026-10-11) in VSCodium,
  # installed once if missing; offline or before codium exists it says so (docs/toolchain/development/README.md)
  home.activation.codiumRemoteSsh = lib.mkIf (lib.elem "dev" config.dram.roles)
    (lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ -x /usr/bin/codium ]; then
        /usr/bin/codium --list-extensions 2>/dev/null | grep -qix jeanp413.open-remote-ssh \
          || run /usr/bin/codium --install-extension jeanp413.open-remote-ssh >/dev/null 2>&1 \
          || echo "Open Remote-SSH not installed (offline?) — codium --install-extension jeanp413.open-remote-ssh"
      fi
    '');

  # dev role: Rust's stable toolchain as rustup's default, once, when none is chosen. rustup
  # alone leaves cargo refusing to run ("could not choose a version"), as on a new host
  # (2026-10-12), where it used to be a step by hand. Offline it says so.
  home.activation.rustupDefault = lib.mkIf (lib.elem "dev" config.dram.roles)
    (lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ -x /usr/bin/rustup ] && ! /usr/bin/rustup default >/dev/null 2>&1; then
        run /usr/bin/rustup default stable >/dev/null 2>&1 \
          || echo "rustup has no default toolchain (offline?) — rustup default stable"
      fi
    '');
}

