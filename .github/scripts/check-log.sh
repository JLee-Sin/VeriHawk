#!/usr/bin/env bash
# Fails unless a push added at least one line to LOG.md.
# Usage: check-log.sh BEFORE AFTER DEFAULT_BRANCH
# To check unpushed commits: check-log.sh origin/main HEAD main
set -euo pipefail

before=$1 after=$2 default_branch=$3

fail() {
  echo "::error::$1"
  exit 1
}

if [[ $before =~ ^0+$ ]]; then
  # A new branch has no previous commit, so compare with where it left the default branch.
  before=$(git merge-base "origin/$default_branch" "$after") ||
    fail "This branch shares no history with $default_branch, so LOG.md can't be checked."
elif ! git cat-file -e "$before^{commit}" 2>/dev/null; then
  # A force push drops the old commit from the branch, but GitHub still serves it by hash.
  git fetch --quiet origin "$before" ||
    fail "Can't find the previous commit $before, so LOG.md can't be checked."
fi

if git diff --quiet "$before" "$after"; then
  echo "This push changes no files, so no log entry is needed."
  exit 0
fi

added=$(git diff --unified=0 "$before" "$after" -- LOG.md | grep -cE '^\+[^+]*[[:alnum:]]' || true)
if ((added == 0)); then
  fail "LOG.md has no new entry. Add one describing this push, then push again."
fi
echo "LOG.md gained $added lines."
