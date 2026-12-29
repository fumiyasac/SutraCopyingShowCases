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
| T04 (garden slice) | `PlaceFeatureTests.gardenLoadsThenGalleryOpensAndClosesOnLastIndex`, `FixturesTests.gardenPlaceHasThreePhotosFromAssetCatalog` | ✅ (garden only) | P1. Sights category -> garden detail -> gallery index 1 -> 2 -> close(lastIndex:2). 5-category pass and Reduce-Motion behavior remain for P3. |
| T05 | — | 🕒 | — |
| T06 | partial via `FixtureContentClientTests.storyEmptyIDsArrayReturnsNothing`, `storyQueryRainMatchesOnlyRainStory` | ✅ (partial) | P1. Query / empty-ids. Pagination boundary and failures come with S01. |
| T07 | — | 🕒 | — |
| T08 | — | 🕒 | — |
| T09 (fixture clock) | `DomainTests.endedWhenEndsAtIsBeforeNow` | ✅ (domain) | P1. Fixture `now` = 2027-04-10 10:00 JST; API side owes the real APP_NOW integration in lane B. |
| T10 | — | 🕒 | — |

## Harness self-tests (H1..H7)

| ID | What it checks | Status | Note |
|----|----------------|--------|------|
| H1 | L0 detects feature → feature import | 🕒 | `scripts/check-deps.sh` structure in place but vacuous until the second feature tab lands. |
| H2 | L0 detects Japanese UI string | ✅ | Session 2026-12-30, `docs/testing.md`. |
| H3 | L0 detects "rain" leak in fixtures | ✅ (via check-content) | Session 2026-12-30. `scripts/check-content.py` would flag a tag/title/summary leak; exercised in P1 by inspection. |
| H4 | TestStore T01 fails when generation check is removed | 🕒 | Requires P2. |
| H5 | reviewer flags shared cancel ID | 🕒 | Requires P2/P3. |
| H6 | PreToolUse hook blocks generated-file edit | ✅ | Session 2026-12-30. |
| H7 | Stop hook requires review record | ✅ | Session 2026-12-30. |
