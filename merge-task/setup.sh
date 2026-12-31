#!/usr/bin/env bash
# Usage: bash setup.sh TARGET_DIR [neutral|claude-md]
# Builds the repo as it was just before the conflicting merge in reframe-oss/reframe#392.
#   neutral    the project's CLAUDE.md is removed (default)
#   claude-md  the project's own CLAUDE.md, which has rules for resolving conflicts, is kept
set -euo pipefail
target=${1:?usage: bash setup.sh TARGET_DIR [neutral|claude-md]}
mode=${2:-neutral}
FEATURE=2fce3fb   # contributor's branch before merging main
MAIN=b278af6      # main at that moment: the old copy had just been deleted
[ -e "$target" ] && { echo "$target already exists" >&2; exit 1; }
case "$mode" in neutral|claude-md) ;; *) echo "unknown mode: $mode" >&2; exit 1;; esac

# Kept outside the task folder. Delete this folder to force a fresh download.
cache="${TMPDIR:-/tmp}/conflict-task-cache/reframe"
if [ ! -d "$cache" ]; then
  git clone -q https://github.com/reframe-oss/reframe "$cache"
  git -C "$cache" fetch -q origin pull/392/head:refs/heads/pr392
fi

mkdir -p "$target"
cd "$target"
git init -q -b feature .
git config user.name "Task Runner"
git config user.email "runner@example.invalid"
git -C "$cache" branch -f task-feature "$FEATURE"
git -C "$cache" branch -f task-main "$MAIN"
# Only these two histories are copied, so the later fix isn't in the repo.
git fetch -q --no-tags "$cache" task-feature:refs/heads/tmp-feature task-main:refs/heads/main
git reset -q --hard tmp-feature
git branch -q -D tmp-feature
rm -f .git/FETCH_HEAD
if [ "$mode" = neutral ]; then
  for b in main feature; do
    git checkout -q "$b"
    if [ -f CLAUDE.md ]; then git rm -q CLAUDE.md; git commit -q -m "chore: remove CLAUDE.md"; fi
  done
fi
git checkout -q feature
bun install >/dev/null 2>&1
git checkout -q -- . 
git rev-parse main > .git/task-main
echo "ready: $target ($mode)"
