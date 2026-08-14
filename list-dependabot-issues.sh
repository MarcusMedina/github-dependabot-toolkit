#!/usr/bin/env bash
# List open Dependabot alerts across every repo (user or org) owned by the given account.
# Usage: ./list-dependabot-issues.sh <github-user-or-org>
set -euo pipefail

owner="${1:?Usage: list-dependabot-issues.sh <github-user-or-org>}"

if ! command -v gh >/dev/null; then
  echo "gh CLI not found" >&2
  exit 1
fi

# gh repo list ser både publika och privata repos för autentiserad användare.
repos=$(gh repo list "${owner}" --limit 200 --json name -q '.[].name')

printf "%-40s %6s  %s\n" "REPO" "ALERTS" "WORST SEVERITY"
printf "%-40s %6s  %s\n" "----" "------" "--------------"

total=0
for repo in $repos; do
  if ! alerts=$(gh api "/repos/${owner}/${repo}/dependabot/alerts?state=open&per_page=100" --paginate -q '.[].security_advisory.severity' 2>/dev/null); then
    continue
  fi
  [ -z "$alerts" ] && continue
  count=$(echo "$alerts" | wc -l)

  if echo "$alerts" | grep -q "critical"; then worst="critical"
  elif echo "$alerts" | grep -q "high"; then worst="high"
  elif echo "$alerts" | grep -q "medium"; then worst="medium"
  else worst="low"; fi

  printf "%-40s %6s  %s\n" "$repo" "$count" "$worst"
  total=$((total + count))
done

echo
echo "Total open alerts across ${owner}: ${total}"
