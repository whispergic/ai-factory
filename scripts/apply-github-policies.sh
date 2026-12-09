#!/usr/bin/env bash
# Apply the GitHub policies in policies/github/ to the given repositories.
# Usage: scripts/apply-github-policies.sh sh4r-common ai-factory
# Needs: gh, logged in as an admin of the whispergic organization.
set -euo pipefail

ORG=whispergic
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SETTINGS="$ROOT/policies/github/repo-settings.json"
RULESET="$ROOT/policies/github/rulesets/main-protection.json"
NAME=$(jq -r .name "$RULESET")

for repo in "$@"; do
  echo "== $ORG/$repo"

  gh api -X PATCH "repos/$ORG/$repo" --input "$SETTINGS" --silent
  echo "   repo settings applied"

  # Update the ruleset if it already exists, otherwise create it.
  id=$(gh api "repos/$ORG/$repo/rulesets" --jq ".[] | select(.name == \"$NAME\") | .id")
  if [ -n "$id" ]; then
    gh api -X PUT "repos/$ORG/$repo/rulesets/$id" --input "$RULESET" --silent
    echo "   ruleset '$NAME' updated"
  else
    gh api -X POST "repos/$ORG/$repo/rulesets" --input "$RULESET" --silent
    echo "   ruleset '$NAME' created"
  fi
done
