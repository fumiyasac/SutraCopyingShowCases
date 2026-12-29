# Kanazawa Walk

English-only iOS app (SwiftUI + TCA) with a Go/GraphQL/MySQL backend.
Spec: `docs/spec/KanazawaWalk-Master.md`. Always read §00–§03, then only the sections
for your task. Start from `docs/STATE.md`. Update it before you finish.

## Commands

- Fast check: `make verify-fast`
- Full check: `make verify` | UI: `make verify-ui` | Live: `make verify-live`
- Backend (P1+): `make dev` | `make seed` | `make down`
- After editing `graphql/`: `make graphql-codegen`

## Rules you cannot infer from the code

- Report to the user in Japanese. App copy, identifiers and commit subjects are English.
- Features never import each other's tab feature or `GraphQLAPI`. Cross-tab navigation
  lives in `AppFeature`.
- TCA 1.25+ syntax only. Check the resolved checkout
  (`iOSApplication/.build/checkouts`) before using an API you are unsure of.
- `fixtures/content.json` is the single source for the MySQL seed and the app fixture.
- Only `story-rain` may contain the letters "rain" in title, summary or tags.
- "Passed" means you ran it in this session. Otherwise write "not run" and the command.
- Ask before pushing, opening a PR, changing the bundle ID or signing, or deleting
  volumes.

## Decisions

See `docs/decisions.md` (D-01..D-08). Changing a `D-xx` requires a new entry, not an
in-place edit.

## Harness

- Hooks live under `scripts/hooks/`; `.claude/settings.json` wires them to PreToolUse
  and Stop. Other agents can run the same checks via `make verify-fast`.
- Self-tests H1..H7 are described in §08 of the spec and tracked in
  `docs/testing.md` (created once the harness is first exercised).
