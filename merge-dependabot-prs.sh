#!/usr/bin/env bash
# Find and merge every open Dependabot pull request across all repos owned by a user/org.
# Only merges PRs that are actually clean/mergeable with no failing checks — anything
# conflicting gets a "@dependabot rebase" comment instead of being force-resolved,
# and anything with a failing check is left alone and reported.
# Usage: ./merge-dependabot-prs.sh <github-user-or-org> [--dry-run]
set -euo pipefail

owner="${1:?Usage: merge-dependabot-prs.sh <github-user-or-org> [--dry-run]}"
dry_run="${2:-}"

if ! command -v gh >/dev/null; then
  echo "gh CLI not found" >&2
  exit 1
fi

repos=$(gh repo list "${owner}" --limit 200 --json name -q '.[].name')

printf "%-40s %-6s %-45s %s\n" "REPO" "PR#" "TITLE" "RESULT"
printf "%-40s %-6s %-45s %s\n" "----" "---" "-----" "------"

for repo in $repos; do
  prs=$(gh pr list -R "${owner}/${repo}" --author "app/dependabot" --state open \
    --json number,title,mergeable,mergeStateStatus -q '.[]' 2>/dev/null) || continue
  [ -z "$prs" ] && continue

  echo "$prs" | jq -c '.' | while read -r pr; do
    num=$(echo "$pr" | jq -r '.number')
    title=$(echo "$pr" | jq -r '.title')
    mergeable=$(echo "$pr" | jq -r '.mergeable')

    if [ "$dry_run" = "--dry-run" ]; then
      printf "%-40s %-6s %-45s %s\n" "$repo" "#$num" "$title" "(dry-run) $mergeable"
      continue
    fi

    failing=$(gh pr checks -R "${owner}/${repo}" "$num" 2>/dev/null | grep -ic "fail" || true)

    if [ "$mergeable" = "CONFLICTING" ]; then
      gh pr comment -R "${owner}/${repo}" "$num" --body "@dependabot rebase" >/dev/null 2>&1
      printf "%-40s %-6s %-45s %s\n" "$repo" "#$num" "$title" "conflict -> asked dependabot to rebase"
    elif [ "$failing" != "0" ]; then
      printf "%-40s %-6s %-45s %s\n" "$repo" "#$num" "$title" "SKIPPED (failing checks)"
    else
      if gh pr merge -R "${owner}/${repo}" "$num" --squash --delete-branch >/dev/null 2>&1; then
        printf "%-40s %-6s %-45s %s\n" "$repo" "#$num" "$title" "merged"
      else
        printf "%-40s %-6s %-45s %s\n" "$repo" "#$num" "$title" "FAILED to merge"
      fi
    fi
  done
done
