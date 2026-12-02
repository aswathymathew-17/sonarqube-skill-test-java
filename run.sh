#!/usr/bin/env bash
# End-to-end local loop: scan -> fetch -> Claude fixes -> test -> draft PR.
# Run from the repo root on a clean `main` branch:   ./run.sh
set -euo pipefail
cd "$(dirname "$0")"
[ -f .env ] && set -a && source .env && set +a
: "${SONAR_TOKEN:?set SONAR_TOKEN in .env}"
HOST="${SONAR_HOST:-https://sonarcloud.io}"
MAX_ATTEMPTS=2
BASE_BRANCH="$(git rev-parse --abbrev-ref HEAD)"

[ -z "$(git status --porcelain)" ] || { echo "Working tree not clean. Commit or stash first."; exit 1; }

echo "== 1/5 Scan $BASE_BRANCH =="
mvn -q clean verify sonar:sonar \
  -Dsonar.host.url="$HOST" -Dsonar.organization="$SONAR_ORG" \
  -Dsonar.projectKey="$SONAR_PROJECT_KEY" -Dsonar.token="$SONAR_TOKEN"
echo "Waiting for SonarQube to finish processing..."
scripts/wait-for-sonar.sh

echo "== 2/5 Fetch findings =="
scripts/fetch-issues.sh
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

echo "== 3/5 Claude fixes (max $MAX_ATTEMPTS attempts) =="
ok=0; FEEDBACK=""
for attempt in $(seq 1 $MAX_ATTEMPTS); do
  echo "-- attempt $attempt --"
  claude -p "$PROMPT $FEEDBACK" \
    --allowedTools "Read,Edit,Write,Glob,Grep,Bash(mvn -q test:*),Bash(mvn test:*)" \
    --max-turns 30

  # Safety net: undo any edits to protected files.
  git checkout -- pom.xml run.sh scripts .gitignore 2>/dev/null || true

  if mvn -q test >test.log 2>&1; then ok=1; break; fi
  FEEDBACK="The previous attempt broke the build/tests. Fix this failure first: $(tail -40 test.log)"
done
[ "$ok" = 1 ] || { echo "Tests still failing after $MAX_ATTEMPTS attempts. Branch $FIX_BRANCH left for inspection."; exit 1; }

echo "== 4/5 Re-scan the fix (optional) =="
if [ "${RESCAN:-0}" = "1" ]; then
  mvn -q clean verify sonar:sonar -Dsonar.host.url="$HOST" -Dsonar.organization="$SONAR_ORG" \
    -Dsonar.projectKey="$SONAR_PROJECT_KEY" -Dsonar.token="$SONAR_TOKEN" \
    -Dsonar.branch.name="$FIX_BRANCH" || true
else
  echo "Skipped (set RESCAN=1 to enable; branch analysis may need a paid plan for private repos)."
fi

echo "== 5/5 Commit and open draft PR =="
git add -A src
git commit -m "fix: resolve SonarQube issues (automated)"
{
  echo "## Automated SonarQube remediation"
  echo "Issues found: $(jq '.issues|length' issues.json)"
  echo; cat fix-notes.md 2>/dev/null || true
  echo; echo "**Validation:** \`mvn test\` passed. Please review before merging."
} > summary.md
if git remote get-url origin >/dev/null 2>&1; then
  git push -u origin "$FIX_BRANCH"
  gh pr create --draft --base "$BASE_BRANCH" --head "$FIX_BRANCH" \
    --title "fix: SonarQube remediation (automated)" --body-file summary.md
else
  echo "No git remote set. Review locally with: git diff $BASE_BRANCH..$FIX_BRANCH"
fi
