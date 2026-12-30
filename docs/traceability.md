# Traceability

ID (screen / scenario) → test name → last known result. Updated as features land.

**Last full run: 2026-12-31 on `main`.**
`make verify-fast` → L0 OK.
`swift test --package-path iOSApplication` → **53 tests in 16 suites, all
green** (Domain 7 · Clients 6 · Fixtures 21 · Place 2 · Stories 7 ·
Itineraries 2 · Explore 3 · App 2 · Infrastructure 3). Stories gained a
reducer-level stale-firstPageResponse-drop case for H4.
`make verify-ui` → 3 snapshot tests on iPhone 17 Pro iOS 26.2
(Explore Light / Dark / xxxLarge Dynamic Type) match baselines.
`xcodebuild -scheme KanazawaWalk-Fixture / -Live -skipMacroValidation build`
→ BUILD SUCCEEDED on both. Release build + `nm` check → 0 Fixtures
symbols leaked.
**Live E2E T07**: `make dev` → iPhone 17 Pro iOS 26.2 Simulator →
KanazawaWalk-Live app → Explore renders from real backend; API access
log shows POST /graphql requests. Fixture Explore (Light + Dark) also
captured. See `docs/handoff-screens/`.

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
| T04 (Reduce Motion) | code path in `GalleryView` | ✅ | P5. `@Environment(\.accessibilityReduceMotion)` branches to a cross-fade pager with Prev / Next buttons. Index state transitions unchanged, so the gallery close-to-third-photo contract from PlaceFeatureTests still holds. |
| T05 | `ItinerariesFeatureT05Tests.*` (2) | ✅ | P3. |
| T06 | `FixturePaginationT06Tests.*` (11), `FixtureContentClientTests` (2) | ✅ | P2. |
| T07 | Manual: `make dev` + Live scheme on Simulator | ✅ | 2026-12-31. `make dev` brought up MySQL 8.4.6 + migrate + seed + api on :4001. `/healthz → {"status":"ok"}`. HomeQuery returned the expected hero (place-garden) / picks / stories / itineraries. StoriesQuery with `query:"rain"` returned only `story-rain`. The KanazawaWalk-Live-built app installed on iPhone 17 Pro iOS 26.2 rendered the Explore tab identically to Fixture; API access log showed the two POST /graphql requests. Screenshots in `docs/handoff-screens/`. |
| T06 (API side) | `backend/internal/graph TestT06_StoriesPagingAndIntersection` | ✅ (per lane B agent report) | Verified inside the Docker test container as part of `make test-api`. |
| T09 (API side) | `backend/internal/graph TestT09_EventFilteringByAppNow` | ✅ (per lane B agent report) | Same source. |
| T08 | `CrossTabDelegateTests.*` (2), `check-english.sh`, `KWImage.exists` branch, `ExploreSnapshotTests.*` (3) | ✅ (automated for Explore; VoiceOver / ja_JP still manual) | P3 + P5. English-only copy, tab-cross, card vs save-button separable, Explore Light / Dark / xxxLarge via snapshot (`make verify-ui`). Pending: VoiceOver assertions and Japanese-locale device check. Extend snapshot pattern to remaining screens as time permits. |
| T09 | `FixtureClockT09Tests.*` (3) | ✅ | P3. |
| T10 | `LiveParityT10Tests.*` (3) | ✅ (fixture-shaped JSON) | P4. URLProtocol-stubbed Apollo transport produces the same IDs / order / cursor / nil as the fixture for `stories(query:"rain")`, `places(.sights)`, and `place(unknown)`. Running T10 against a real backend is the T07 half of this pair. |

## Harness self-tests (H1..H7)

| ID | What it checks | Status | Note |
|----|----------------|--------|------|
| H1 | L0 detects feature → feature import | ✅ | P5. Injected `import StoriesFeature` into `ExploreFeature.swift`; `scripts/check-deps.sh` flagged it and exited 1. Evidence in `docs/testing.md`. |
| H2 | L0 detects Japanese UI string | ✅ | P2. |
| H3 | L0 detects "rain" leak in fixtures | ✅ | P5. Appended `"rain"` to `story-hands.tags`; `scripts/check-content.sh` flagged and exited 1. |
| H4 | TestStore `reducerDropsFirstPageSuccessFromOlderGeneration` | ✅ | P5. Reducer receives `firstPageResponse(.success/.failure, generation: currentGen - 1)` directly and the gate rejects both. Defect injection confirmed both directions: removing the `guard gen == state.generation` fails the test; restoring passes. |
| H5 | reviewer flags shared cancel ID | 🕒 | No candidate diff today; `.claude/agents/reviewer.md` runs on the first real case. |
| H6 | PreToolUse hook blocks generated-file edit | ✅ | P0. |
| H7 | Stop hook requires review record | ✅ | P0. |
