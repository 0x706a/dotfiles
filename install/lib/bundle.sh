#!/usr/bin/env bash
# Sourced, not run: the git bundle that carries this repo to a host or an installer
# (docs/operations/releases/pushes.md). bin/push-host.sh and bin/serve-clone.sh both bundle
# through it, so the two carry the same refs: one branch and the tags merged into it. A tag
# that is not an ancestor of the branch (the archive tags, say) reaches commits the branch
# does not, and never travels.
#
#   bundle_history <repo> <branch> <file>   writes <file>: <branch> and every tag whose commit
#                                           is an ancestor of it, nothing else; then
#                                           bundle_check on it. Exit 1 (the bundle removed, the
#                                           reason on stderr) when git fails or the check refuses
#   bundle_check <repo> <branch> <file>     every ref <file> carries is <branch> or a tag whose
#                                           commit is an ancestor of <branch>; exit 1 and the
#                                           refs that are not, on stderr, otherwise
#
# needs:  bash, git
# alone:  yes: any repo whose bundles should carry one branch's history
# here:   sourced by bin/push-host.sh and bin/serve-clone.sh; tests/push-bundle.sh covers it
#         (bin/check.sh §25)
# see:    install/lib/README.md, docs/operations/releases/pushes.md

# SPDX-FileCopyrightText: 2026 Patrick Jordan
# SPDX-License-Identifier: MIT

bundle_history() {
  local repo="$1" br="$2" out="$3" tags
  # full ref names: a branch named like a tag cannot stand in for it
  tags="$(git -C "$repo" tag --merged "$br" | sed 's|^|refs/tags/|')" || return 1
  # shellcheck disable=SC2086 # git refuses a tag name with a space, so the list splits cleanly
  if ! git -C "$repo" bundle create -q "$out" "$br" $tags; then
    rm -f "$out"
    echo "error: git bundle create failed for $br" >&2
    return 1
  fi
  bundle_check "$repo" "$br" "$out" || {
    rm -f "$out"
    return 1
  }
}

bundle_check() {
  local repo="$1" br="$2" file="$3" heads sha ref bad=""
  heads="$(git -C "$repo" bundle list-heads "$file")" || {
    echo "error: $file is not a git bundle" >&2
    return 1
  }
  while read -r sha ref; do
    [ -n "$ref" ] || continue
    case "$ref" in
      "refs/heads/$br" | "$br") ;;
      refs/tags/*)
        git -C "$repo" merge-base --is-ancestor "$sha^{commit}" "$br" 2>/dev/null || bad="$bad ${ref#refs/tags/}"
        ;;
      *) bad="$bad $ref" ;;
    esac
  done <<<"$heads"
  [ -z "$bad" ] && return 0
  echo "error: refusing a bundle that carries what $br does not reach:$bad" >&2
  return 1
}
