# workflows

[Operations](../../docs/operations/README.md) › [Quality](../../docs/operations/quality/README.md) › [CI](../../docs/operations/quality/README.md#ci)

The GitHub Actions workflows: the same two gates a host runs, on each push; a daily upgrade canary against Arch's live repos; and a weekly bump of `flake.lock`.
Each action is pinned to a commit, with its tag in a comment, so a moved tag cannot change what runs.

## Contents

| File | When | What it runs |
|---|---|---|
| `check.yml` | each push and pull request, Mondays at 06:17 UTC, and by hand | `nix flake check --all-systems --no-build` and `bin/check.sh`, with shellcheck and a pinned shfmt |
| `canary.yml` | daily at 04:41 UTC, and by hand | `bin/check-pkgdeps.py` against today's core, extra and multilib; `tests/host-packages-container.sh` in `archlinux:base`, each Arch host's declared set through `pacman -Sp` with a stand-in `[dram]`; then the issue |
| `update-lock.yml` | Mondays at 05:23 UTC, and by hand | `nix flake update` as a pull request; `dram update --full` does the same on a host |

## How it is wired here

Actions reads only the `*.yml` files of this folder, so this README runs nothing.
No README goes one level up in `.github/`: GitHub would show it in place of the repo's own front page.
A pull request that `update-lock.yml` opens with the default token starts no `check.yml` run.
A merge by hand is a person's push, and it runs `check.yml` on master; a merge made with the default token, by auto-merge or a workflow, starts none, and the next weekly run checks the lock.

`check.yml` checks the tree, and `flake.lock` pins it: its weekly run sees a newer runner and the lock's age, not Arch or nixpkgs moving.
`canary.yml` reads Arch's live repos.
When either of its checks fails, its last job opens an issue labelled `canary` (creating the label the first time) with the failing lines, or comments on the one already open; when both pass, it closes the open one.
The issue also warns when `flake.lock`'s nixpkgs is more than 30 days old.
That job alone may write issues; the others read the repo.
The canary checks what GitHub's copy of the repo holds, so it is only as current as the last push.
