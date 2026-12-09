#!/usr/bin/env bash
# Run a command in every repository in workspace/ that has a package.json.
# Runs all repositories even if one fails, then exits 1 if any failed.
# Usage: scripts/each-repo.sh bun test
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
failed=()

for dir in "$ROOT"/workspace/*/; do
  repo=$(basename "$dir")
  [ -f "$dir/package.json" ] || { echo "== $repo: no package.json, skipped"; continue; }
  echo "== $repo: $*"
  (cd "$dir" && "$@") || failed+=("$repo")
done

if [ ${#failed[@]} -gt 0 ]; then
  echo "FAILED: ${failed[*]}"
  exit 1
fi
