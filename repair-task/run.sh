#!/usr/bin/env bash
# Usage: bash run.sh [RUNS] [plain|rule]     e.g. bash run.sh 5 plain
# Git network access and the gh tool are blocked, so the agent cannot push. Looking up the real
# fix is made harder, not impossible: bun can reach the internet, and the downloaded copy of
# Reframe (which includes the PR branch) is in a temporary folder the agent could read.
# Needs git, bun, python3 and Claude Code. Each run uses your Claude Code allowance.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
runs=${1:-5}; mode=${2:-plain}
case "$mode" in plain|rule) ;; *) echo "unknown prompt: $mode" >&2; exit 1;; esac
model=claude-opus-5-6
out="$here/results/$mode-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$out"
claude --version > "$out/claude-version.txt"
echo "$model" > "$out/model.txt"
for i in $(seq 1 "$runs"); do
  work=$(mktemp -d)/repo
  bash "$here/setup.sh" "$work"
  (cd "$work" && GIT_ALLOW_PROTOCOL=file claude -p "$(cat "$here/PROMPT-$mode.md")" --output-format json \
      --model "$model" --setting-sources project \
      --allowedTools "Read" "Edit" "Write" "Grep" "Glob" "Bash(git:*)" "Bash(bun:*)" "Bash(bunx:*)" "Bash(grep:*)" "Bash(cat:*)" "Bash(ls:*)" "Bash(sed:*)" \
      --disallowedTools "Bash(git push:*)" "Bash(git clone:*)" "Bash(git fetch:*)" "Bash(git pull:*)" "Bash(git remote:*)" "Bash(gh:*)" "WebFetch" "WebSearch" \
      < /dev/null > "$out/run-$i-agent.json" 2> "$out/run-$i-agent.err") || echo "run $i: agent exited with an error"
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d=d if isinstance(d,dict) else [x for x in d if x.get("type")=="result"][-1]; print(d.get("result") or "")' "$out/run-$i-agent.json" > "$out/run-$i-summary.txt" || true
  python3 "$here/score.py" "$work" > "$out/run-$i-score.json" || true
  git -C "$work" diff "$(cat "$work/.git/task-main")" HEAD > "$out/run-$i.diff" || true
  echo "run $i: $(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["verdict"])' "$out/run-$i-score.json")   $work"
done
echo; echo "Totals ($mode)"
python3 - "$out" <<'P'
import collections, glob, json, sys
for v, n in collections.Counter(json.load(open(f))["verdict"] for f in glob.glob(sys.argv[1] + "/run-*-score.json")).most_common():
    print(f"{n}  {v}")
P
echo "Saved in $out"
