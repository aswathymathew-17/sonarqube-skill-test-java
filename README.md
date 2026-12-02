# sonar-java-demo

Tiny Java 17 / Maven project with **deliberate** Sonar issues, used to test the loop:
push -> SonarQube Cloud scan -> Claude Code fixes -> tests -> draft PR.

## Planted issues
| File | Issue types |
|---|---|
| `UserService.java` | hard-coded password, SQL injection, unclosed resources, possible NPE, empty catch, unused method/variable/parameter |
| `OrderCalculator.java` | high cognitive complexity, `==` on strings, repeated literal, commented-out code |

Tests pass as-is (`mvn test`), so any failure after Claude's change is a regression it caused.

## Setup
1. Create a GitHub repo and push this folder to `main`.
2. In SonarQube Cloud: import the repo, switch **Automatic Analysis OFF** (Administration -> Analysis Method).
3. Copy `.env.example` to `.env` and fill in token, org key, project key. Also put org/project key in `pom.xml` properties if you prefer.
4. Install: Java 17+, Maven, `jq`, `gh` (logged in), Claude Code (logged in or `ANTHROPIC_API_KEY`).

## Run
```bash
mvn test                 # sanity check, should pass
./run.sh                 # full loop, ends with a draft PR
```
Manual pieces: `scripts/fetch-issues.sh` (just fetch `issues.json`), or run `claude` yourself with the prompt in `run.sh`.

## Notes
- Claude only edits files; `run.sh` does commit/push/PR. Max 2 fix attempts.
- Protected files (pom.xml, scripts, run.sh) are restored if touched.
- Scripts were written but not run against a live Sonar project yet; expect to tweak the wait time or API params on first run.
