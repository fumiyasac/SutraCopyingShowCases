# Traceability

ID (screen / scenario) → test name → last known result. Updated as features land.

## Status legend

- ✅ **passed** — executed in a referenced session, evidence linked.
- ❌ **failed** — last run failed; see note.
- 🕒 **not run** — the test does not exist yet or the environment couldn't run it.

## Scenarios

| ID | Test(s) | Status | Evidence / Note |
|----|---------|--------|-----------------|
| T01 | — | 🕒 | StoriesFeature not yet implemented (P2). |
| T01b | — | 🕒 | — |
| T02 | — | 🕒 | — |
| T03 | — | 🕒 | — |
| T04 | — | 🕒 | — |
| T05 | — | 🕒 | — |
| T06 | — | 🕒 | — |
| T07 | — | 🕒 | — |
| T08 | — | 🕒 | — |
| T09 | — | 🕒 | — |
| T10 | — | 🕒 | — |

## Harness self-tests (H1..H7)

| ID | What it checks | Status | Note |
|----|----------------|--------|------|
| H1 | L0 detects feature → feature import | 🕒 | Requires feature modules (P1+). |
| H2 | L0 detects Japanese UI string | 🕒 | Scripted via `scripts/check-english.sh`; needs a demo flip. |
| H3 | L0 detects "grain" leak in fixtures | 🕒 | Requires `fixtures/content.json` (P1). |
| H4 | TestStore T01 fails when generation check is removed | 🕒 | Requires P2. |
| H5 | reviewer flags shared cancel ID | 🕒 | Requires P2/P3. |
| H6 | PreToolUse hook blocks generated-file edit | 🕒 | Requires one generated file to point at. |
| H7 | Stop hook requires review record | 🕒 | — |
