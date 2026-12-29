# Harness Self-Tests

Spec §08 "ハーネス自身の試験". Each row flips one defect, confirms the harness catches
it, then restores. Keep this file current as the harness grows.

## H2 — L0 detects a Japanese UI string

- **Defect.** Change `Text("Hello, world!")` in `AppFeature/ContentView.swift` to
  `Text("こんにちは")`.
- **Expectation.** `scripts/check-english.sh` reports `ContentView.swift:23` and
  exits non-zero; `make verify-fast` fails.
- **Result (2026-12-30, main @ 9dda82d + staged harness).** Observed:
  ```
  Non-English string literal(s) found. App copy must be English (spec §04).
  iOSApplication/Sources/AppFeature/ContentView.swift:23:            Text("こんにちは")
  detected (exit=1)
  ```
  After `git checkout --` restore, `scripts/check-english.sh` is clean.

## H6 — PreToolUse hook blocks generated / snapshot / secrets edits

- **Defect.** Agent attempts to Edit a generated path, a snapshot, or a `.env*` file.
- **Expectation.** `scripts/hooks/protect-files.sh` exits 2 with a message. `.env.example`
  is allowed.
- **Result (2026-12-30).** Five simulated inputs produced the expected outcomes:
  - `Sources/GraphQLAPI/Foo.swift` → blocked (exit 2).
  - `x/__Snapshots__/foo.png` → blocked (exit 2).
  - `.env.example` → allowed (exit 0).
  - `.env` → blocked (exit 2).
  - `Sources/AppFeature/Foo.swift` → allowed (exit 0).

## H7 — Stop hook requires a review record for the current diff

- **Defect.** Stop a turn while the product tree differs from `origin/main` without
  writing `artifacts/reviews/<key>.md`.
- **Expectation.** `scripts/hooks/before-stop.sh` exits 2 and prints the required path.
  After the review file is written, exit 0. `stop_hook_active=true` bypasses.
- **Result (2026-12-30).** Observed in that order (key `1babe1ef…`):
  - without review → exit 2, message naming the expected path.
  - with review file present → exit 0.
  - `{"stop_hook_active":true}` → exit 0.

## Not yet exercised

H1 (deps direction), H3 (fixtures leak), H4 (TestStore generation), H5 (reviewer flag)
all depend on modules or data that arrive in P1+. Covered by `scripts/check-deps.sh`
(structure present, vacuous today) and by future `scripts/check-content` for H3.
