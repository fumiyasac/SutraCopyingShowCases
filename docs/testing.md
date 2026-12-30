# Harness Self-Tests

Spec §08 "ハーネス自身の試験" and the T-table coverage notes. Each row flips
one defect or exercises the matching integration, confirms the harness
catches / implements it, then records the result.

## H2 — L0 detects a Japanese UI string

- **Defect.** Inject `let _h2Probe = "こんにちは"` into
  `iOSApplication/Sources/AppFeature/AppFeature.swift`.
- **Expectation.** `scripts/check-english.sh` reports the file and line and
  exits non-zero; `make verify-fast` fails. Comments-only Japanese stays
  allowed.
- **Result (2026-12-30).** Observed: the script matched the string literal,
  `make verify-fast` failed, and after `git checkout --` the restore the L0
  pass was green again.

## H6 — PreToolUse hook blocks generated / snapshot / secrets edits

- Covered 2026-12-30. Five simulated inputs behave as expected.

## H7 — Stop hook requires a review record for the current diff

- Covered 2026-12-30. Three cases validated (no review → blocked; present →
  allowed; `stop_hook_active=true` → always allowed).

## T04 — five categories pass without pollution (P3)

- **Test.** `ExploreFeatureTests.ExploreFeatureT04Tests.eachCategoryLoadsOnlyItsOwnPlaces`.
- Pushes Food, Shopping, Sights, Stays, and Events category lists in
  sequence, pops between each, and asserts the pushed `CategoryListFeature`
  ends up with exactly the two expected PlaceIDs. No cross-category
  leakage.
- **Garden sub-slice** (T04's gallery part): `PlaceFeatureTests.gardenLoads
  ThenGalleryOpensAndClosesOnLastIndex` — already green since P1.
- **Reduce Motion** variant and 5-full-screen snapshot pass need
  SnapshotTesting + Simulator; still 🕒 pending.

## T05 — plan B stop 2 round-trip (P3)

- **Test.** `ItinerariesFeatureTests.ItinerariesFeatureT05Tests.planBStop
  TwoPushesPlaceAndBackKeepsDetailRow`.
- Opens plan-b, taps stop 2 (place-gold), checks the pushed PlaceFeature has
  `showsRelatedStories=false` (so the detail cannot leak back to Explore),
  then pops and verifies the itinerary detail is still loaded on top of the
  Itineraries stack — spec §04 I02 "戻ると同じプランの同じ行".

## T08 — Japanese device setting, max font, Dark, VoiceOver, missing image, cross-tab

| Sub-item | Coverage | Status |
|---|---|---|
| App copy is English only | `scripts/check-english.sh` run in `make verify-fast`. Any Japanese string literal fails the build. | ✅ automated |
| Tab-cross navigation (rule 2) | `CrossTabDelegateTests` in `AppFeatureTests` | ✅ automated |
| Place / story cards stay interactive separately from the save button | PlaceFeature test and StoryFeature test exercise the delegate seam for the save toggle without touching the surrounding content state. | ✅ automated (reducer-level) |
| Missing image fallback | `DesignSystem.KWImage.exists(_:)` guards the real `UIImage(named:in:)` lookup; `KWCoverImage` falls back to `KWPhotoPlaceholder`. | ⚠️ codepath present; visual verification pending |
| Dynamic Type (max font), Dark mode, VoiceOver | Requires Simulator + snapshot / accessibility assertions. | 🕒 pending — needs `SnapshotTesting` + a Fixture-config UI test target |
| Japanese locale device | Covered indirectly: no `Localizable` catalog with Japanese entries; development region is `en` by Xcode default. | ⚠️ string catalog audit not yet mechanised |

## T09 — fixture `now` filters ended events (P3)

- **Tests.** `FixturesTests.FixtureClockT09Tests.*` (3 cases, all green).
- Covers the `place-lights.endsAt - 1s` and the `endsAt` boundary; also
  asserts `place(id:)` still returns an ended event so the UI can render
  "This event has ended."

## Not yet exercised

- H1 (feature-to-feature import check) is wired in `scripts/check-deps.sh`
  but vacuous until two feature modules try to import each other.
- H3 (rain-leak) and H4 (TestStore generation) are covered by their
  respective per-domain tests (`scripts/check-content.py`, generation gate
  in StoriesFeature) but a one-shot regression harness that *mutates* the
  production code and confirms detection remains 🕒.
- H5 (reviewer flags shared cancel ID) will run once a candidate shared
  cancel ID enters the codebase; `.agents/*` prompts are in place.
