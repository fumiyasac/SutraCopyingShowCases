# Design (P1)

## Figma

- File: **Kanazawa Walk — iOS 26**
  <https://www.figma.com/design/RSM88BlEJCcVGaO3PzPoxy/Kanazawa-Walk-%E2%80%94-iOS-26?node-id=12-5>
- **Status: not yet populated.** This Claude Code session has no writable Figma
  MCP surface, so the Figma file is **未完了** per spec §07. The source of
  design truth right now is this document, the color tokens in
  `DesignSystem/Tokens.swift`, and `docs/spec/KanazawaWalk-Master.md`.
- Next step for the human (or a future session with a writable MCP):
  1. Create pages 00 Cover / 01 Foundations / 02 Components / 03 Screens / 04
     States / 05 Prototype / 06 Handoff.
  2. Register the Variables below (2 modes: Light / Dark) and Text Styles.
  3. Build the Components listed below in Auto Layout.
  4. Lay out the 8 screens with IDs E01, E02, E03, G01, S01, S02, I01, I02.
  5. Wire the three prototypes (see spec §07).
  6. Add the Handoff table pairing Frame → screen ID → Reducer → asset key.

## Color Variables (Light / Dark)

| Role | Light | Dark | Usage |
|------|-------|------|-------|
| paper | `#FAF8F3` | `#151A19` | Background |
| surface | `#FFFFFF` | `#1F2624` | Cards |
| ink | `#222B29` | `#F2EEE6` | Body / headings |
| inkSecondary | `#5A6461` | `#B4BCB8` | Captions, meta |
| vermilion | `#A43E35` | `#E58A7F` | Save, selected, wordmark. ≤ 3 per screen. |
| moss | `#446653` | `#9CC3AA` | Transit time, links |
| categoryFood | `#F5D7A8` | `#4A3A1E` | Food & Drink tile |
| categoryShopping | `#CDE2C9` | `#2C4030` | Shopping tile |
| categorySights | `#BCE0E1` | `#234042` | Sights & Streets tile |
| categoryStays | `#F8E8A8` | `#454020` | Stays tile |
| categoryEvents | `#F2C4BE` | `#4B2F2B` | Events tile |

Contrast: every pair against `paper` clears 4.5:1 (minimum: inkSecondary / paper
Light at 5.77). Recompute if a hex changes.

## Dimensions & Type

- Reference width 393pt; horizontal page margin 20pt.
- Spacing scale: 8 / 12 / 16 / 24 / 32 pt (see `KWSpacing`).
- Tap targets ≥ 44 × 44 pt.
- Aspects: hero 4:3 · place/story 3:2 · plan 16:9 · banner 2:1 (`KWAspect`).
- Headings `.serif`; body is system sans. Dynamic Type via `.body` / `.footnote`
  / `.caption`. Add 4-6 pt extra line spacing where used.

## Components (to build in Figma)

Story card · Place card · Plan card · Category tile · Save button (idle /
saved / in-flight / failed) · Search field · Stop row · State message.

## Screens → Reducers → Assets

| ID | Screen | Reducer (iOS) | Primary asset keys (fixture) |
|----|--------|---------------|------------------------------|
| E01 | Explore home | `ExploreFeature` | garden-pond, banner-stories, banner-plans |
| E02 | Category list | `CategoryListFeature` (inside ExploreFeature.Path) | category-specific covers |
| E03 | Place / Event | `PlaceFeature` | garden-pond, garden-pine, garden-water (place-garden); others per place |
| G01 | Gallery | `GalleryFeature` | place photos passed in by caller |
| S01 | Stories list | (P2) | banner-stories, story-rain, story-hands, story-tea, story-pond |
| S02 | Story detail | (P2) | story cover + placewise illustrations |
| I01 | Itineraries list | (P3) | banner-plans, plan-a, plan-b |
| I02 | Itinerary detail | (P3) | per-stop place covers |

## Accessibility (P1 commitments already in code)

- `gallery.close` and the position text `"N of M"` carry identifiers.
- `KWCoverImage` falls back to `KWPhotoPlaceholder` (paper + system "photo")
  and sets `accessibilityHidden` when there is no photo.
- No hex values in View code; the guard is the absence of literal colors.

## What is **not yet** decided

- Exact font weights for the `.serif` headings beyond `.semibold` in P1 code.
- Snapshot baselines (added when SnapshotTesting is wired in P2).
- Whether to introduce a dedicated `banner-stories` / `banner-plans` component
  overlay style (Figma decision).
