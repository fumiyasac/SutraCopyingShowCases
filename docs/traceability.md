# Traceability

ID (screen / scenario) → test name → last known result. Updated as features land.

## Status legend

- ✅ **passed** — executed in a referenced session, evidence linked.
- ❌ **failed** — last run failed; see note.
- 🕒 **not run** — the test does not exist yet or the environment couldn't run it.

## Scenarios

| ID | Test(s) | Status | Evidence / Note |
|----|---------|--------|-----------------|
| T01 | `StoriesFeatureTests.T01Tests.fastTypingDoesNotFireUntil300ms` | ✅ | P2. r/ra/rain inside one virtual instant; 299ms gives 0 calls; +1ms gives exactly 1 call with query="rain". |
| T01b | `StoriesFeatureTests.T01bTests.trailingSpaceDoesNotCancelInflight`, `retypeReachesTheFinalCondition` | ✅ | P2. "rain " keeps generation / status; "rain → rai → rain" ends on .loaded with request "rain". |
| T02 (reducer) | `StoryFeatureTests.loadsAndSaveTapEmitsDelegate`, `saveButtonIsNoOpWhenDisabledDueToCorruption`, `notFoundWhenStoryAbsent` | ✅ (reducer) | P2. End-to-end restart-and-persist via XCUITest is still pending (P3). |
| T03 | `FavoritesClientTests.*` (6) | ✅ | P2. Empty-when-missing, round-trip sorted, corrupt-JSON does not clobber, unknown version blocks save, reset moves aside + writes empty, concurrent writes serialize through the actor. |
| T04 (garden slice) | `PlaceFeatureTests.gardenLoadsThenGalleryOpensAndClosesOnLastIndex`, `FixturesTests.gardenPlaceHasThreePhotosFromAssetCatalog` | ✅ (garden only) | P1. 5-category pass + Reduce-Motion behavior remain for P3. |
| T05 | — | 🕒 | — |
| T06 | `FixturePaginationT06Tests.*` (11), `FixtureContentClientTests.storyQueryRainMatchesOnlyRainStory`, `storyEmptyIDsArrayReturnsNothing` | ✅ | P2. first=2 pages + cursor + retry, empty string, `%` / `_` literal, ids=[], unknown ID, intersect, first clamp. |
| T07 | — | 🕒 | — |
| T08 | — | 🕒 | — |
| T09 (fixture clock) | `DomainTests.endedWhenEndsAtIsBeforeNow` | ✅ (domain) | P1. API-side APP_NOW integration lives in lane B. |
| T10 | — | 🕒 | — |

## Harness self-tests (H1..H7)

| ID | What it checks | Status | Note |
|----|----------------|--------|------|
| H1 | L0 detects feature → feature import | 🕒 | `scripts/check-deps.sh` structure is in place and vacuous today; fires once a second feature tab imports another. |
| H2 | L0 detects Japanese UI string | ✅ | Re-verified on 2026-12-30 after `scripts/check-english.sh` was rewritten in perl (comments are allowed Japanese; string literals are not). |
| H3 | L0 detects "rain" leak in fixtures | ✅ | `scripts/check-content.py`. |
| H4 | TestStore T01 fails when generation check is removed | 🕒 | Reducer uses the generation gate; a mutation test harness would bite here. Deferred. |
| H5 | reviewer flags shared cancel ID | 🕒 | Requires P3. |
| H6 | PreToolUse hook blocks generated-file edit | ✅ | 2026-12-30. |
| H7 | Stop hook requires review record | ✅ | 2026-12-30. |
