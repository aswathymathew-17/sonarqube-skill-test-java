#!/usr/bin/env bash
# End-to-end local loop: scan -> fetch -> Claude fixes -> test -> (re-scan) -> draft PR.
# Run from the repo root on a clean `main` branch:   ./run.sh
# Optional env: RESCAN=1 (before/after Sonar comparison), NOTIFY_WEBHOOK=<url> (POST on failure)
set -euo pipefail
cd "$(dirname "$0")"
[ -f .env ] && set -a && source .env && set +a
: "${SONAR_TOKEN:?set SONAR_TOKEN in .env}"
HOST="${SONAR_HOST:-https://sonarcloud.io}"
MAX_ATTEMPTS=2
BASE_BRANCH="$(git rev-parse --abbrev-ref HEAD)"
START=$SECONDS

[ -z "$(git status --porcelain)" ] || { echo "Working tree not clean. Commit or stash first."; exit 1; }

scan() {  # $1 = optional branch name
  local extra=()
  [ -n "${1:-}" ] && extra=(-Dsonar.branch.name="$1")
  mvn -q clean verify sonar:sonar \
    -Dsonar.host.url="$HOST" -Dsonar.organization="$SONAR_ORG" \
    -Dsonar.projectKey="$SONAR_PROJECT_KEY" -Dsonar.token="$SONAR_TOKEN" "${extra[@]}"
  scripts/wait-for-sonar.sh
}

echo "== 1/5 Scan $BASE_BRANCH =="
scan

echo "== 2/5 Fetch findings =="
scripts/fetch-issues.sh
cp issues.json issues-before.json
if [ "$(jq -r .gate issues.json)" = "OK" ] && [ "$(jq '.issues|length' issues.json)" = "0" ]; then
  echo "Nothing to fix."; exit 0
fi

FIX_BRANCH="sonar-fix/$(date +%Y%m%d-%H%M%S)"
git checkout -b "$FIX_BRANCH"

PROMPT='Read issues.json (SonarQube findings for this Java/Maven repo).
For each issue: find the root cause in the code and fix it with the smallest safe change.
Rules:
- Edit only files under src/main/java. You may add or extend tests under src/test/java.
- Do NOT touch pom.xml, run.sh, scripts/, .env or any CI/config file.
- Keep public method signatures unchanged unless an issue cannot be fixed otherwise.
- Do not run git commands. Do not commit or push.
- Run `mvn -q test` to verify your changes.
- Write fix-notes.md: for each issue give rule, file:line, root cause, and what you changed.'

fail() {  # leave the branch in place, say so clearly, optionally notify
  local msg="Sonar auto-fix FAILED after $MAX_ATTEMPTS attempts. Branch '$FIX_BRANCH' left locally with the last attempt's changes uncommitted. See test.log and claude-run-*.json. Nothing was pushed."
  echo "!! $msg" >&2
  if [ -n "${NOTIFY_WEBHOOK:-}" ]; then
    curl -sf -X POST -H 'Content-Type: application/json' \
      -d "$(jq -n --arg t "$msg" '{text:$t}')" "$NOTIFY_WEBHOOK" >/dev/null || true
  fi
  exit 1
}

echo "== 3/5 Claude fixes (max $MAX_ATTEMPTS attempts) =="
ok=0; FEEDBACK=""; ATTEMPTS=0
for attempt in $(seq 1 $MAX_ATTEMPTS); do
  ATTEMPTS=$attempt
  echo "-- attempt $attempt --"
  claude -p "$PROMPT $FEEDBACK" \
    --allowedTools "Read,Edit,Write,Glob,Grep,Bash(mvn -q test:*),Bash(mvn test:*)" \
    --max-turns 30 --output-format json > "claude-run-$attempt.json" || true
  jq -r '.result // "(no result)"' "claude-run-$attempt.json" 2>/dev/null || true

  # Safety net: undo any edits to protected files.
  git checkout -- pom.xml run.sh scripts .gitignore 2>/dev/null || true

  if mvn -q test >test.log 2>&1; then ok=1; break; fi
  FEEDBACK="The previous attempt broke the build/tests. Fix this failure first: $(tail -40 test.log)"
done
[ "$ok" = 1 ] || fail

# Claude cost/time, summed over attempts
read -r COST CLAUDE_MS TURNS < <(jq -s -r '[(map(.total_cost_usd//0)|add), (map(.duration_ms//0)|add), (map(.num_turns//0)|add)] | @tsv' claude-run-*.json)

echo "== 4/5 Re-scan the fix (optional) =="
AFTER_OK=0
if [ "${RESCAN:-0}" = "1" ]; then
  if scan "$FIX_BRANCH" && OUT=issues-after.json scripts/fetch-issues.sh "$FIX_BRANCH"; then
    AFTER_OK=1
  else
    echo "Re-scan/fetch failed (branch analysis may be unavailable on this plan). Continuing without 'after' data." >&2
  fi
else
  echo "Skipped (set RESCAN=1 to enable; branch analysis may need a paid plan for private repos)."
fi

echo "== 5/5 Commit and open draft PR =="
git add -A src
git commit -m "fix: resolve SonarQube issues (automated)"

count_by_type() { jq -r --arg t "$2" '[.issues[]|select(.type==$t)]|length' "$1"; }
{
  echo "## Automated SonarQube remediation"
  echo "Issues found: $(jq '.issues|length' issues-before.json)"
  echo
  echo "### Quality gate: before vs after"
  echo "| | Before | After (Sonar re-scan) |"
  echo "|---|---|---|"
  if [ "$AFTER_OK" = 1 ]; then
    A_GATE="$(jq -r .gate issues-after.json)"; A_ALL="$(jq '.issues|length' issues-after.json)"
  else
    A_GATE="not re-scanned"; A_ALL="not re-scanned"
  fi
  echo "| Gate status | $(jq -r .gate issues-before.json) | $A_GATE |"
  echo "| Total issues | $(jq '.issues|length' issues-before.json) | $A_ALL |"
  for t in BUG VULNERABILITY CODE_SMELL SECURITY_HOTSPOT; do
    if [ "$AFTER_OK" = 1 ]; then A="$(count_by_type issues-after.json $t)"; else A="not re-scanned"; fi
    echo "| $t | $(count_by_type issues-before.json $t) | $A |"
  done
  echo
  echo "### Claude run cost and time"
  echo "- Attempts: $ATTEMPTS of $MAX_ATTEMPTS, turns: $TURNS"
  echo "- Claude cost: \$$(printf '%.2f' "$COST") (as reported by Claude Code)"
  echo "- Claude time: $((CLAUDE_MS/1000))s; whole loop wall-clock: $((SECONDS-START))s"
  echo
  cat fix-notes.md 2>/dev/null || true
  echo; echo "**Validation:** \`mvn test\` passed. Please review before merging."
} > summary.md
if git remote get-url origin >/dev/null 2>&1; then
  git push -u origin "$FIX_BRANCH"
  gh pr create --draft --base "$BASE_BRANCH" --head "$FIX_BRANCH" \
    --title "fix: SonarQube remediation (automated)" --body-file summary.md
else
  echo "No git remote set. Review locally with: git diff $BASE_BRANCH..$FIX_BRANCH"
fi
