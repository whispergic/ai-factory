#!/usr/bin/env bash
# Clone every repository of the organization that is missing from workspace/,
# then install dependencies in ai-factory and in every repository.
# Needs: gh (logged in), bun.
set -euo pipefail

ORG=whispergic
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

for repo in $(gh repo list "$ORG" --limit 100 --json name --jq '.[].name'); do
  [ "$repo" = "ai-factory" ] && continue
  if [ -d "$ROOT/workspace/$repo" ]; then
    echo "== $repo: already cloned"
  else
    gh repo clone "$ORG/$repo" "$ROOT/workspace/$repo"
  fi
done

(cd "$ROOT" && bun install)
"$ROOT/scripts/each-repo.sh" bun install
