# Decisions

Append-only. Each entry: ID, decision, reason, how-to-revert. Initial D-01..D-08 copied
from docs/spec/KanazawaWalk-Master.md §03 and are editable only with human approval
because they affect the "必須" scope (toolchain floor, dependency majors, device scope).

## D-01 — Reuse the existing App target

**Decision.** Keep the existing App target and xcodeproj. Switch the entry view from
`ContentView` to a future `AppView`. Bundle ID and signing stay as-is. Only the display
name changes to "Kanazawa Walk".

**Reason.** The existing app shows only "Hello, world!"; there is no behavior to
preserve. Making a new target would churn provisioning and history for no benefit.

**Revert.** Restore `ContentView()` in `SutraCopyingShowCasesApp.body` and the previous
display name in Info.plist / target settings.

## D-02 — TCA 1.25.0..<2.0.0 with 2-deprecation trait

**Decision.** Pin swift-composable-architecture to `1.25.0 ..< 2.0.0` and enable the
`ComposableArchitecture2Deprecations` package trait on all consumers.

**Reason.** 1.25 rewrites navigation scope syntax and `onChange`; the pre-1.25 forms are
deprecated. We would write new code twice if we targeted 1.19.

**Revert.** Lower the floor to `from: "1.19.0"` and drop the trait. Mechanical.

## D-03 — Apollo iOS 2.x

**Decision.** Pin apollo-ios to `2.0.0 ..< 3.0.0`. No operations exist yet, so there is
nothing to port.

**Reason.** 2.0 makes async/await the default surface. Writing 1.x callbacks now would
immediately be legacy.

**Revert.** Drop the floor back to `from: "1.19.0"` and restore the old `GraphQLClient`.

## D-04 — tools-version 6.2, existing Swift 5 mode, new Swift 6 mode

**Decision.** `iOSApplication/Package.swift` goes to `swift-tools-version: 6.2`.
Existing targets keep `swiftLanguageModes: [.v5]` for now; new modules declare `.v6`.

**Reason.** `.iOS(.v26)` requires tools 6.2+. Tools 6.x defaults to Swift 6 mode when
not specified; being explicit lets us migrate target-by-target.

**Revert.** Lower tools-version and `.iOS(.v17)`. Breaks the iOS 26 Liquid Glass
dependency so would require a spec change.

## D-05 — iPhone portrait only

**Decision.** `TARGETED_DEVICE_FAMILY = "1"`, portrait only. No iPad layout in v1.

**Reason.** Design scope of the first version.

**Revert.** Restore `"1,2"` plus landscape orientations, add iPad layouts.

## D-06 — MySQL 8.4 LTS, pinned to patch

**Decision.** Backend uses MySQL 8.4 LTS; Docker image pinned to a specific patch.

**Reason.** 8.0 goes end-of-life in April 2026.

**Revert.** Downgrade the tag (but you'll lose support).

## D-07 — New modules do not depend on SDWebImage, Common, Extensions

**Decision.** `DesignSystem`, `Domain`, `Clients`, `Fixtures`, and new feature modules
do not import `Common`, `Extensions`, or SDWebImage. Images are bundled.

**Reason.** The legacy helpers are small and mostly unused. Dragging them into the new
architecture would propagate style conventions we no longer want.

**Revert.** Re-add the dependencies target-by-target as concrete needs appear.

## D-08 — OS-standard nav/tab appearance; Japanese texture in content area

**Decision.** Do not configure global `UINavigationBar` / `UITabBar` appearances. Let
Liquid Glass render the chrome; apply the paper color, serif headlines, and vermilion /
moss accents only inside the content area.

**Reason.** Overriding chrome breaks visually on OS updates; the prior green bar
clashes with the palette in §07.

**Revert.** Reinstate the `setupNavigationAppearnces` / `setupTabBarAppearances`
helpers in `AppDelegate`.

## Toolchain pick (recorded here, not a design decision)

- Installed Xcode: **27.2** (Build 27B52).
- CI and local work use the Xcode 27.x line, per §03 "CIも同じメジャー版にそろえる".
- iOS 26 Simulator runtimes available: 26.0 / 26.1 / 26.2 / 26.5. iOS 27.2 also present.
- Pre-change build (`iPhone Simulator, generic`) of scheme `SutraCopyingShowCases`
  succeeded against the Swift-tools-5.9 / `.iOS(.v17)` package. Log kept locally in
  `artifacts/baseline/build-before.txt`.

## D-new 1 — gqlparser executor, not gqlgen (backend)

**Decision.** The Go backend parses and executes the SDL with
`vektah/gqlparser/v2` plus hand-written resolvers rather than generating code
with gqlgen.

**Reason.** The SDL in `graphql/schema.graphqls` is the single contract shared
with the iOS Apollo codegen. gqlgen would add a second code-generation step
(and a second set of generated files to review). The hand-rolled executor is
small enough to audit directly and keeps the "SDL = contract" invariant.

**Revert.** Add `backend/gqlgen.yml`, generate into `backend/internal/graph/
generated/`, and swap the executor in `backend/cmd/api/main.go` to the
generated server.

## D-new 2 — DB_PORT 3316 default, API 4001

**Decision.** `.env.example` defaults MySQL's host-side port to **3316** and
the API port to **4001**. Both are overridable.

**Reason.** 3306 / 3307 commonly collide with other local MySQL instances on
contributors' machines. 4000 collides with common dev-server defaults. The
iOS `KanazawaWalk-Live` scheme pins
`KANAZAWA_API_URL=http://localhost:4001/graphql` so the handoff is one
command away from a working E2E.

**Revert.** Overwrite the env var in `.env` or in the scheme.

## D-new 3 — `make test-api` runs inside Docker

**Decision.** `make test-api` builds a short-lived test image, starts a
scratch MySQL service, and executes `go test ./...` inside the container.
Hosts do not need Go installed.

**Reason.** Removes the "please install Go 1.23" step from the handoff and
makes the test matrix on CI identical to the one contributors see locally.

**Revert.** Add a `test-api-host` target that runs `go test` on the host and
point CI at it; keep the Docker target for reproducibility.
