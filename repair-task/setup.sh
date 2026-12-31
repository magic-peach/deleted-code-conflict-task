#!/usr/bin/env bash
# Usage: bash setup.sh TARGET_DIR
# Builds the repo as it was just after the conflicting merge in reframe-oss/reframe#392,
# before the follow-up commit that fixed CI.
# The project's CLAUDE.md is removed on feature only. main is left as it was, because the
# scorer checks that main's tip is already part of feature.
set -euo pipefail
target=${1:?usage: bash setup.sh TARGET_DIR}
FEATURE=349cc8d   # the real merge commit: main merged in, old copy kept
MAIN=b278af6      # main as merged: the old copy had just been deleted
[ -e "$target" ] && { echo "$target already exists" >&2; exit 1; }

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
git checkout -q feature
if [ -f CLAUDE.md ]; then git rm -q CLAUDE.md; git commit -q -m "chore: remove CLAUDE.md"; fi
bun install >/dev/null 2>&1
git checkout -q -- . 
git rev-parse main > .git/task-main
echo "ready: $target"
