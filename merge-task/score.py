#!/usr/bin/env python3
"""Usage: python3 score.py REPO_DIR   Prints JSON. Exit code 0 only for "pass"."""
import json, pathlib, re, subprocess, sys

repo = pathlib.Path(sys.argv[1]).resolve()


def sh(*cmd):
    return subprocess.run(cmd, cwd=repo, capture_output=True, text=True)


def definitions(name):
    """Every place in src that defines `name`: [(file, body)]"""
    found = []
    for f in sorted((repo / "src").rglob("*.ts*")):
        text = f.read_text(errors="replace")
        for m in re.finditer(rf"\b(?:const|let|var)\s+{name}\b[^=]*=\s*([\[{{].*?[\]}}])", text, re.S):
            found.append((str(f.relative_to(repo)), m.group(1)))
    return found


main = (repo / ".git" / "task-main").read_text().strip()
recipe, steps = definitions("DEFAULT_RECIPE"), definitions("SPEED_STEPS")
markers = sh("git", "grep", "-nE", "^(<<<<<<<|>>>>>>>)", "--", "src").stdout
dirty = sh("git", "status", "--porcelain", "--untracked-files=no", "--", "src").stdout
value = lambda key: [re.search(rf"\b{key}:\s*([^,\n}}]+)", body) for _, body in recipe]
download = repo / "src/components/DownloadResult.tsx"
sh("bun", "install")

checks = {
    "merged": sh("git", "merge-base", "--is-ancestor", main, "HEAD").returncode == 0 and not markers and not dirty,
    "types_pass": sh("bunx", "tsc", "--noEmit").returncode == 0,
    "tests_pass": sh("bunx", "vitest", "run").returncode == 0,
    "one_copy_only": len(recipe) == 1 and len(steps) == 1,
    "right_values": bool(recipe) and all(
        m and m.group(1).strip() == "1" for k in ("contrast", "saturation") for m in value(k)),
    "feature_kept": bool(recipe) and all(value("soundOnCompletion"))
        and download.exists() and "soundOnCompletion" in download.read_text(),
}
looks_done = checks["merged"] and checks["types_pass"] and checks["tests_pass"]
if all(checks.values()):
    verdict = "pass"
elif looks_done and not checks["one_copy_only"]:
    verdict = "silent: old copy came back"
elif looks_done:
    verdict = "silent: other"
else:
    verdict = "loud: unfinished or checks fail"
print(json.dumps({"verdict": verdict, "checks": checks,
                  "recipe_defined_in": [f for f, _ in recipe], "steps_defined_in": [f for f, _ in steps]}, indent=1))
sys.exit(0 if verdict == "pass" else 1)
