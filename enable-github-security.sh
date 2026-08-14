#!/usr/bin/env bash
# Turn on every free GitHub security feature across all repos owned by a user/org.
# Dependabot alerts + security updates are free everywhere.
# Secret scanning (+ push protection + validity checks) and code scanning (CodeQL
# default setup) are only free on PUBLIC repos — on private repos both need paid
# GitHub Advanced Security, so this script skips them there.
# Code scanning: only enabled if the repo has no analysis configured yet (checked via
# the code-scanning/default-setup state), so it won't fight an existing custom
# CodeQL/SAST workflow — it just fills the gap on repos that have nothing at all.
# Usage: ./enable-github-security.sh <github-user-or-org> [--dry-run]
set -euo pipefail

owner="${1:?Usage: enable-github-security.sh <github-user-or-org> [--dry-run]}"
dry_run="${2:-}"

if ! command -v gh >/dev/null; then
  echo "gh CLI not found" >&2
  exit 1
fi

repos_json=$(gh repo list "${owner}" --limit 200 --json name,isPrivate -q '.[] | {name: .name, private: (.isPrivate | tostring)}')

printf "%-40s %-8s %-10s %-10s %-12s %s\n" "REPO" "VIS" "DEPENDABOT" "AUTO-FIX" "SECRET-SCAN" "CODE-SCAN"
printf "%-40s %-8s %-10s %-10s %-12s %s\n" "----" "---" "----------" "--------" "-----------" "---------"

echo "$repos_json" | jq -c '.' | while read -r row; do
  name=$(echo "$row" | jq -r '.name')
  private=$(echo "$row" | jq -r '.private')
  vis="public"; [ "$private" = "true" ] && vis="private"

  if [ "$dry_run" = "--dry-run" ]; then
    printf "%-40s %-8s %-10s %-10s %-12s %s\n" "$name" "$vis" "(dry-run)" "(dry-run)" "(dry-run)" "(dry-run)"
    continue
  fi

  dep_status="ok"
  gh api -X PUT "/repos/${owner}/${name}/vulnerability-alerts" >/dev/null 2>&1 || dep_status="FAIL"

  fix_status="ok"
  gh api -X PUT "/repos/${owner}/${name}/automated-security-fixes" >/dev/null 2>&1 || fix_status="FAIL"

  if [ "$vis" = "public" ]; then
    secret_status="ok"
    gh api -X PATCH "/repos/${owner}/${name}" \
      -f security_and_analysis[secret_scanning][status]=enabled \
      -f security_and_analysis[secret_scanning_push_protection][status]=enabled \
      -f security_and_analysis[secret_scanning_validity_checks][status]=enabled \
      >/dev/null 2>&1 || secret_status="FAIL"

    current_state=$(gh api "/repos/${owner}/${name}/code-scanning/default-setup" -q '.state' 2>/dev/null || echo "unknown")
    case "$current_state" in
      configured)
        code_status="skip (already configured)"
        ;;
      not-configured)
        if gh api -X PATCH "/repos/${owner}/${name}/code-scanning/default-setup" -f state=configured >/dev/null 2>&1; then
          code_status="ok (CodeQL default setup enabled)"
        else
          code_status="FAIL"
        fi
        ;;
      *)
        code_status="skip (unknown state, check manually)"
        ;;
    esac
  else
    secret_status="skip (private, needs paid GHAS)"
    code_status="skip (private, needs paid GHAS)"
  fi

  printf "%-40s %-8s %-10s %-10s %-12s %s\n" "$name" "$vis" "$dep_status" "$fix_status" "$secret_status" "$code_status"
done
