---
name: sonar-fix
description: Fix SonarQube findings in this Java/Maven repo from issues.json, explain root causes, and verify with mvn test. Use when asked to remediate Sonar issues.
---

# Sonar remediation

1. Read `issues.json` (fields: file, line, rule, type, severity, message; plus failed gate conditions).
2. Fix vulnerabilities and bugs first, then code smells, smallest safe change each.
3. Typical fixes: parameterised SQL (PreparedStatement), try-with-resources, null checks,
   `.equals()` instead of `==`, move secrets to env vars, remove dead code, extract constants,
   split high-complexity methods.
4. Never edit pom.xml, scripts/, run.sh, CI files, or .env. Never run git commands.
5. Run `mvn -q test`. If it fails, fix the cause before finishing.
6. Write `fix-notes.md`: per issue, rule, file:line, root cause, change made.
