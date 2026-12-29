# STATE

更新：2026-12-30 (JST) / branch `main` / HEAD `b6e8c89`

## 現在のフェーズと次の1手

**P1 ほぼ完了（Figma のみ未）。** 次は P2（Stories テスト駆動実装）。開始文は
§10 の P2 行を新しい会話で送る。

## 完了（P1）

- `graphql/schema.graphqls`（§06 の SDL そのまま）と `scripts/check-sdl.sh`。
- `fixtures/content.json`（10 スポット + 4 英語ストーリー + 2 プラン + home）。
  `scripts/check-content.py` で参照整合・分類・event 時刻順・rain 漏れ・
  ストーリー語数と `minutes = ceil(words/200)`・立ち寄りの最終 `nextMinutes=0` を
  機械検査。`make verify-fast` に組み込み。
- `Domain` モジュール（Foundation のみ、Swift 6）：型付き ID、Value 型、
  Itinerary.totalMinutes、SearchTerm 正規化。7 テスト合格。
- `DesignSystem` モジュール：KWColor（11 トークン、Light/Dark 動的）、
  KWSpacing、KWAspect、KWImage、KWCoverImage / KWPhotoPlaceholder。
  `KanazawaWalk.xcassets`（20 写真 + 2 バナー）を同梱。View 内に 16 進値なし。
- `Clients` モジュール：`@DependencyClient ContentClient`。testValue は
  unimplemented。`swift-dependencies` を直接依存に昇格。
- `Fixtures` モジュール：`content.json` を 1 回ロードして Domain 型に resolve
  した `FixtureContent.shared` と、`ContentClient.fixture`
  （正規化 / publishedAt 降順 + ID 昇順 / first を 1..30 でクランプ /
  `<storyID>|<epoch>` カーソル / ids=[] は 0 件）。7 テスト合格。
- `GalleryFeature`（G01）と `PlaceFeature`（E03）：TCA 1.25+ の @Reducer /
  @ObservableState / ViewAction / @CasePathable。写真拡大はオーバーレイで
  実装（シートや fullScreenCover ではない）。`PlaceFeature` は Related stories
  を `showsRelatedStories` フラグで制御（§04 規則 4）。TestStore 2 件合格。
- `ExploreFeature`（E01 + E02 スキャフォルド）：NavigationStack の
  StackState<Path.State>、hero → PlaceFeature、Sights バナー → CategoryList →
  PlaceFeature。Picks・Stories/Itineraries バナーは P2 以降。
- `AppFeature`：3 タブ TabView。Explore 以外は P2/P3 のプレースホルダー。
  `SutraCopyingShowCases` App の起動点を `ContentView` → `AppView` に差し替え、
  `prepareDependencies` で `.contentClient = .fixture`。
- `docs/design.md`：Figma 未着手の事実とトークン・寸法・対応表の正本。
- Build：`xcodebuild -scheme KanazawaWalk-Fixture ... -skipMacroValidation
  build` 成功（iOS 26 Simulator SDK）。
- Tests：`swift test` 合計 16 件合格（Domain 7 / Fixtures 7 / PlaceFeature 2）。

## 作業中（ファイルと残り）

- なし（P1 範囲として）。

## 不合格・未実行（理由、再開コマンド）

- **Figma 未着手**（人の確認待ち）。この CLI セッションに書き込み可能な Figma
  MCP がないため、`docs/design.md` にトークン・寸法・対応表を残して納品は
  **未完了**（spec §07 の指示通り）。P2 開始前に人がファイルを作成するか、
  書き込み可能な MCP 付きセッションで実行する。
- **実機 / Simulator 表示確認未実施**。再開：`xcodebuild test -scheme
  KanazawaWalk-Fixture -destination 'platform=iOS Simulator,name=iPhone 17
  Pro,OS=26.2'` か、Xcode で Fixture scheme を Run。
- **スナップショットテスト未導入**（P2 で swift-snapshot-testing を追加）。
- **ExploreFeature 単体の TestStore 未追加**。Place 側の遷移は
  PlaceFeatureTests でカバー済み。

## 人の回答待ち

- Figma ファイルを現在の `docs/design.md` の内容で起こす作業を引き受けるか、
  書き込み可能な Figma MCP を用意するか。

## 次の担当者がはまりそうな点

- `swift build` は macOS 向けにも走る。DesignSystem は `#if canImport(UIKit)`
  で包んで macOS でスキップ、Reducer（Domain + TCA Action）は macOS でも
  ビルドできるようガードを外してある。Feature View（SwiftUI の UIKit 側 API
  を使うもの）だけ `#if canImport(UIKit)`。
- TCA 1.25+ の @Reducer enum は、`(state:action:)` 引数が deprecate。
  `@Reducer enum Path { ... }` を使い、必要な Equatable は
  `extension Path.State: Equatable {}` のように明示する。
- `PlaceCategory`：Objective-C ランタイムの `Category` typedef と衝突する
  ため Swift 側は `PlaceCategory` に改名している。GraphQL enum 名は SDL では
  `Category` のまま（マッピングは Infrastructure / gqlgen 側で行う）。
- Fixture の JSON は `iOSApplication/Sources/Fixtures/Resources/content.json`
  に **シンボリックリンク**（正本はリポジトリ直下 `fixtures/content.json`）。
  バックエンドの seed と同じファイルを読む。
- `xcodebuild` を CLI から回すとマクロ承認が通っていないため
  `-skipMacroValidation` が必要。Xcode アプリを開けばマクロを信頼できる。
