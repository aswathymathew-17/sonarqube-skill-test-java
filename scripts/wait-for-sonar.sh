#!/usr/bin/env bash
# Block until SonarQube Cloud has finished processing the last scanner upload.
# Reads the compute-engine task id from target/sonar/report-task.txt.
# Usage: scripts/wait-for-sonar.sh [timeout_seconds]   (default 300)
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] && set -a && source .env && set +a
: "${SONAR_TOKEN:?set SONAR_TOKEN in .env}"
HOST="${SONAR_HOST:-https://sonarcloud.io}"
REPORT=target/sonar/report-task.txt
[ -f "$REPORT" ] || { echo "No $REPORT: the scan did not upload a report." >&2; exit 1; }
TASK_ID="$(sed -n 's/^ceTaskId=//p' "$REPORT")"
TIMEOUT="${1:-300}"; WAITED=0
while [ "$WAITED" -lt "$TIMEOUT" ]; do
  STATUS="$(curl -sf -u "$SONAR_TOKEN:" "$HOST/api/ce/task?id=$TASK_ID" | jq -r '.task.status')" || STATUS="UNKNOWN"
  case "$STATUS" in
    SUCCESS)  echo "Sonar analysis processed."; exit 0 ;;
    FAILED|CANCELED) echo "Sonar analysis task $STATUS." >&2; exit 1 ;;
  esac
  sleep 3; WAITED=$((WAITED+3))
done
echo "Timed out after ${TIMEOUT}s waiting for Sonar (last status: $STATUS)." >&2; exit 1
