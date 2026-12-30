# Traceability

ID (screen / scenario) → test name → last known result. Updated as features land.

## Status legend

- ✅ **passed** — executed in a referenced session, evidence linked.
- ❌ **failed** — last run failed; see note.
- 🕒 **not run** — the test does not exist yet or the environment couldn't run it.

## Scenarios

| ID | Test(s) | Status | Evidence / Note |
|----|---------|--------|-----------------|
| T01 | `StoriesFeatureTests.T01Tests.fastTypingDoesNotFireUntil300ms` | ✅ | P2. r/ra/rain inside one virtual instant; 299ms gives 0 calls; +1ms gives 1. |
| T01b | `StoriesFeatureTests.T01bTests.*` (2) | ✅ | P2. Trailing whitespace no-op; rain→rai→rain reaches .loaded. |
| T02 (reducer) | `StoryFeatureTests.*` (3) | ✅ (reducer) | P2. Save-tap emits delegate; unsave keeps body; disabled tap is no-op. UI-level restart test is still 🕒. |
| T03 | `FavoritesClientTests.*` (6) | ✅ | P2. empty / round-trip / corrupt / unknown-version / reset / concurrent. |
| T04 (5 categories) | `ExploreFeatureT04Tests.eachCategoryLoadsOnlyItsOwnPlaces` | ✅ | P3. All 5 category lists resolve cleanly; no mixing. |
| T04 (garden gallery) | `PlaceFeatureTests.gardenLoadsThenGalleryOpensAndClosesOnLastIndex` | ✅ | P1. |
| T04 (Reduce Motion) | — | 🕒 | Needs device / Simulator; GalleryFeature does not yet swap to cross-fade when Reduce Motion is on. |
| T05 | `ItinerariesFeatureT05Tests.*` (2) | ✅ | P3. plan-b sorted order + stop 2 round-trip preserving the detail. |
| T06 | `FixturePaginationT06Tests.*` (11), `FixtureContentClientTests.storyQueryRainMatchesOnlyRainStory`, `storyEmptyIDsArrayReturnsNothing` | ✅ | P2. |
| T07 | — | 🕒 | P4 (live Apollo + Docker). |
| T08 | `CrossTabDelegateTests.*` (2), `check-english.sh`, `KWImage.exists` branch | ✅ (partial) | P3. English-only copy, tab-cross, card vs save-button separable. VoiceOver / Dynamic Type max / Dark / Japanese locale still 🕒 (device-level). |
| T09 | `FixtureClockT09Tests.*` (3) | ✅ | P3. Lights event before / at / after `endsAt`. |
| T10 | — | 🕒 | P4. |

## Harness self-tests (H1..H7)

| ID | What it checks | Status | Note |
|----|----------------|--------|------|
| H1 | L0 detects feature → feature import | 🕒 | `scripts/check-deps.sh` structure is in place and vacuous today. |
| H2 | L0 detects Japanese UI string | ✅ | Re-verified 2026-12-30 after perl rewrite of `scripts/check-english.sh`. |
| H3 | L0 detects "rain" leak in fixtures | ✅ | `scripts/check-content.py` tag/title/summary assertion. |
| H4 | TestStore T01 fails when generation check is removed | 🕒 | Mutation-style defect-injection harness to be added later. |
| H5 | reviewer flags shared cancel ID | 🕒 | Fires once a candidate shared cancel ID enters the codebase. |
| H6 | PreToolUse hook blocks generated-file edit | ✅ | 2026-12-30. |
| H7 | Stop hook requires review record | ✅ | 2026-12-30. |
