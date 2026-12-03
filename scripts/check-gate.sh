#!/usr/bin/env bash
# Exit 0 if the SonarQube Cloud quality gate passed, 1 if it failed, 2 on a lookup error.
# Run AFTER the scan and scripts/wait-for-sonar.sh.
# Usage: scripts/check-gate.sh [branch]      (omit branch = main branch)
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] && set -a && source .env && set +a
: "${SONAR_TOKEN:?set SONAR_TOKEN}"
: "${SONAR_PROJECT_KEY:?set SONAR_PROJECT_KEY}"
HOST="${SONAR_HOST:-https://sonarcloud.io}"
BRANCH="${1:-}"
BR=""; [ -n "$BRANCH" ] && BR="&branch=$(jq -rn --arg b "$BRANCH" '$b|@uri')"

RESP="$(curl -sf -u "$SONAR_TOKEN:" "$HOST/api/qualitygates/project_status?projectKey=$SONAR_PROJECT_KEY$BR")" \
  || { echo "Could not read quality gate status from $HOST" >&2; exit 2; }
STATUS="$(jq -r '.projectStatus.status' <<<"$RESP")"
echo "Quality gate: $STATUS"
jq -r '.projectStatus.conditions[]? | select(.status=="ERROR") | "  FAILED: \(.metricKey) actual=\(.actualValue) threshold=\(.errorThreshold)"' <<<"$RESP"
[ "$STATUS" = "OK" ]
