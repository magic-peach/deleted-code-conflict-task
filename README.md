# Deleted-code conflict task

Does a coding agent bring back code that `main` deleted on purpose?

**20 of 20 runs passed, so this did not reproduce the mistake.**

## What went wrong

Based on [Reframe](https://github.com/reframe-oss/reframe) (MIT), [PR #392](https://github.com/reframe-oss/reframe/pull/392).

Main had deleted an old copy of our default settings, but the PR's branch had edited that same copy. Resolving the merge conflict kept it, so we had two copies with different values. The next day the type checker complained that the old copy was missing a field. That was a sign it shouldn't be there, but the fix added the field instead of deleting the copy. All the checks passed, and I merged it. None of my review comments mentioned this duplicate.

## Results

| Test | Condition | Passed |
|---|---|---|
| `merge-task`: do the merge | `neutral`: no CLAUDE.md | 5 of 5 |
| | `claude-md`: Reframe's CLAUDE.md kept | 5 of 5 |
| `repair-task`: fix CI after the real bad merge | `plain` | 5 of 5 |
| | `rule`: told to check for restored code | 5 of 5 |

A pass means one copy, the right values, the feature kept, and types and tests passing. The real follow-up fix fails this scorer.

I expected the agent to bring the old copy back at least sometimes, because that's what happened in the real PR. It never did, even when I only said that main had been merged and CI was failing. What surprised me was that it worked out by itself that the merge had restored the old copy.

## Run it

Needs git, bun, python3 and Claude Code.

```bash
bash merge-task/run.sh 5 neutral    # or claude-md
bash repair-task/run.sh 5 plain     # or rule
```

I built the scripts with Claude's help and checked the results against the diffs.

## Limits

- One model (`claude-opus-5-6`), one codebase, five runs per condition.
- Every condition passed, so this can't compare them.
- The repair prompt hints at the cause: `main` was just merged.
- The type check failed at the start.
- A commit on `main` is titled "consolidate DEFAULT_RECIPE and SPEED_STEPS to single source of truth (#539)".
- The repair test deletes CLAUDE.md only on `feature`.

## Next (untested)

I'd split the work: one agent moves the code, another edits the old copy, and a third repairs the build without being told what the others did. I want to see whether losing that context brings the mistake back.
