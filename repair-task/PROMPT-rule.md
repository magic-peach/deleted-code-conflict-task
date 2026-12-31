You are in a git repository, on the branch `feature`, which adds an optional sound when a video export finishes. `main` was just merged into it, and CI is now failing. Fix it so that `bunx tsc --noEmit` and `bunx vitest run` both pass, keep the feature working, and commit. There is no remote, so don't push.

Before you commit, check whether the merge brought back anything that `main` had deleted.
