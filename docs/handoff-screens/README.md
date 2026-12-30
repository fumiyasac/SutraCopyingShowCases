# Handoff screenshots

Visual evidence captured on 2026-12-31 as part of the P5 handoff run.
Device: **iPhone 17 Pro, iOS 26.2** Simulator (UDID `549693DB-2C87-4DBF-
90C6-996B777168E1`), built Debug.

| File | Scheme | Mode | Notes |
|---|---|---|---|
| `01-explore.png`      | KanazawaWalk-Fixture | Light | Initial Explore tab. Wordmark + Kenrokuen hero + 5 category tiles (2 columns, Events full-width) + Editor's Picks peeking + tab bar. |
| `02-explore-dark.png` | KanazawaWalk-Fixture | Dark  | Same screen, dark tokens applied. Vermilion/moss/category tints resolve to the dark values from `KWColor`. |
| `03-explore-live.png` | KanazawaWalk-Live    | Light | Same screen hitting the real Go + MySQL backend at `http://localhost:4001/graphql`. Verified the API received the HomeQuery via the api container's access log. |

## How to reproduce

```sh
DEVICE=549693DB-2C87-4DBF-90C6-996B777168E1   # iPhone 17 Pro, iOS 26.2

# Fixture scheme (no backend required)
xcrun simctl boot "$DEVICE"
xcodebuild -scheme KanazawaWalk-Fixture \
  -project iOSApplication/App/SutraCopyingShowCases.xcodeproj \
  -destination "id=$DEVICE" -derivedDataPath /tmp/kw-sim \
  -skipMacroValidation build
xcrun simctl install "$DEVICE" /tmp/kw-sim/Build/Products/Debug-iphonesimulator/SutraCopyingShowCases.app
xcrun simctl launch "$DEVICE" net.just1factory.SutraCopyingShowCases
xcrun simctl io "$DEVICE" screenshot 01-explore.png

# Dark mode variant
xcrun simctl ui "$DEVICE" appearance dark
xcrun simctl terminate "$DEVICE" net.just1factory.SutraCopyingShowCases
xcrun simctl launch "$DEVICE" net.just1factory.SutraCopyingShowCases
xcrun simctl io "$DEVICE" screenshot 02-explore-dark.png
xcrun simctl ui "$DEVICE" appearance light

# Live scheme (backend must be up: `make dev`)
xcodebuild -scheme KanazawaWalk-Live \
  -project iOSApplication/App/SutraCopyingShowCases.xcodeproj \
  -destination "id=$DEVICE" -derivedDataPath /tmp/kw-sim-live \
  -skipMacroValidation build
xcrun simctl terminate "$DEVICE" net.just1factory.SutraCopyingShowCases
xcrun simctl install "$DEVICE" /tmp/kw-sim-live/Build/Products/Debug-iphonesimulator/SutraCopyingShowCases.app
xcrun simctl launch "$DEVICE" net.just1factory.SutraCopyingShowCases \
  --setenv KANAZAWA_LIVE=1 \
  --setenv KANAZAWA_API_URL=http://localhost:4001/graphql
xcrun simctl io "$DEVICE" screenshot 03-explore-live.png
```

Tab-switching, category drill-in, and gallery interaction aren't driven by
`simctl` (no built-in tap). Open the Simulator window in Xcode to walk
through those by hand.
