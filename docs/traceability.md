# Traceability

ID (screen / scenario) → test name → last known result. Updated as features land.

## Status legend

- ✅ **passed** — executed in a referenced session, evidence linked.
- ❌ **failed** — last run failed; see note.
- 🕒 **not run** — the test does not exist yet or the environment couldn't run it.

## Scenarios

| ID | Test(s) | Status | Evidence / Note |
|----|---------|--------|-----------------|
| T01 | `StoriesFeatureTests.T01Tests.*` | ✅ | P2. |
| T01b | `StoriesFeatureTests.T01bTests.*` (2) | ✅ | P2. |
| T02 (reducer) | `StoryFeatureTests.*` (3) | ✅ (reducer) | P2. UI-level restart test still pending. |
| T03 | `FavoritesClientTests.*` (6) | ✅ | P2. |
| T04 (5 categories) | `ExploreFeatureT04Tests.eachCategoryLoadsOnlyItsOwnPlaces` | ✅ | P3. |
| T04 (garden gallery) | `PlaceFeatureTests.gardenLoadsThenGalleryOpensAndClosesOnLastIndex` | ✅ | P1. |
| T04 (Reduce Motion) | — | 🕒 | GalleryFeature does not yet swap to cross-fade when Reduce Motion is on. |
| T05 | `ItinerariesFeatureT05Tests.*` (2) | ✅ | P3. |
| T06 | `FixturePaginationT06Tests.*` (11), `FixtureContentClientTests` (2) | ✅ | P2. |
| T07 | — | 🕒 blocked by lane B | P4. The LiveContentClient is wired and the KanazawaWalk-Live scheme targets localhost:4001; the Go backend / Docker compose has not been started. Reproduction command in STATE.md. |
| T08 | `CrossTabDelegateTests.*` (2), `check-english.sh`, `KWImage.exists` branch | ✅ (partial) | P3. VoiceOver / Dynamic Type max / Dark / Japanese locale still 🕒 (device-level). |
| T09 | `FixtureClockT09Tests.*` (3) | ✅ | P3. |
| T10 | `LiveParityT10Tests.*` (3) | ✅ (fixture-shaped JSON) | P4. URLProtocol-stubbed Apollo transport produces the same IDs / order / cursor / nil as the fixture for `stories(query:"rain")`, `places(.sights)`, and `place(unknown)`. Running T10 against a real backend is the T07 half of this pair. |

## Harness self-tests (H1..H7)

| ID | What it checks | Status | Note |
|----|----------------|--------|------|
| H1 | L0 detects feature → feature import | 🕒 | Vacuous today. |
| H2 | L0 detects Japanese UI string | ✅ | P2. |
| H3 | L0 detects "rain" leak in fixtures | ✅ | `scripts/check-content.py`. |
| H4 | TestStore T01 fails when generation check is removed | 🕒 | Mutation-style defect-injection harness later. |
| H5 | reviewer flags shared cancel ID | 🕒 | Later. |
| H6 | PreToolUse hook blocks generated-file edit | ✅ | P0. |
| H7 | Stop hook requires review record | ✅ | P0. |
