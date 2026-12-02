#!/usr/bin/env bash
# Fetch quality-gate status + open issues from SonarQube Cloud into JSON files.
# Usage: scripts/fetch-issues.sh [branch]      (omit branch = main branch)
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] && set -a && source .env && set +a
: "${SONAR_TOKEN:?set SONAR_TOKEN in .env}"
: "${SONAR_PROJECT_KEY:?set SONAR_PROJECT_KEY in .env}"
: "${SONAR_ORG:?set SONAR_ORG in .env}"
HOST="${SONAR_HOST:-https://sonarcloud.io}"
BRANCH="${1:-}"
OUT="${OUT:-issues.json}"   # output file (default issues.json)
BR=""; [ -n "$BRANCH" ] && BR="&branch=$(jq -rn --arg b "$BRANCH" '$b|@uri')"

curl -sf -u "$SONAR_TOKEN:" \
  "$HOST/api/qualitygates/project_status?projectKey=$SONAR_PROJECT_KEY$BR" \
  -o sonar-status.json

curl -sf -u "$SONAR_TOKEN:" \
  "$HOST/api/issues/search?organization=$SONAR_ORG&componentKeys=$SONAR_PROJECT_KEY&resolved=false&ps=500$BR" \
  -o sonar-issues-raw.json

curl -sf -u "$SONAR_TOKEN:" \
  "$HOST/api/hotspots/search?projectKey=$SONAR_PROJECT_KEY&status=TO_REVIEW&ps=500$BR" \
  -o sonar-hotspots-raw.json

# Slim it down to what Claude needs: file, line, rule, severity, type, message.
jq -n --slurpfile s sonar-status.json --slurpfile i sonar-issues-raw.json --slurpfile h sonar-hotspots-raw.json '{
  gate: $s[0].projectStatus.status,
  failed_conditions: [$s[0].projectStatus.conditions[]? | select(.status=="ERROR")],
  issues: ([$i[0].issues[] | {
    file: (.component | sub("^[^:]+:"; "")),
    line: .line, rule: .rule, type: .type,
    severity: .severity, message: .message
  }] + [$h[0].hotspots[]? | {
    file: (.component | sub("^[^:]+:"; "")),
    line: .line, rule: (.ruleKey // "hotspot"), type: "SECURITY_HOTSPOT",
    severity: .vulnerabilityProbability, message: .message
  }])
}' > "$OUT"
rm -f sonar-issues-raw.json sonar-hotspots-raw.json

echo "Gate: $(jq -r .gate "$OUT") | Issues: $(jq '.issues|length' "$OUT")"
