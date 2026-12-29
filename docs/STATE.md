# STATE

更新：2026-12-30 (JST) / branch `main` / HEAD `38ca2db`

## 現在のフェーズと次の1手

**P2 完了。** 次は P3（全画面統合、E01 Picks / Stories / Itineraries バナー、
I01 / I02、タブをまたぐ遷移、T04 / T05 / T08、Fixture 側の T09）。

## 完了（P2）

- `FavoritesClient` を `Clients` に追加。`FavoritesLiveStore` actor が
  `Application Support/KanazawaWalk/favorites.json` に atomic 書き込み。
  破損 / 未知 version では load は `.corrupted` を返し、`save` を
  `FavoritesWriteError.blockedByCorruption` で停止。`reset()` は原本を
  `favorites.corrupt-<iso8601>.json` に退避してから空集合を書く。
  FavoritesLiveStoreTests 6 件（empty / round-trip / corrupt-JSON /
  未知 version / reset / concurrent writes）全部合格（T03）。
- `StoriesFeature` を新規モジュールで追加。
  - 条件（正規化済み search term, All/Saved, Saved のときの savedIDs）
    と generation を独立に持ち、trailing whitespace だけの変化は完全な
    no-op（T01b）。
  - 300ms デバウンス（`continuousClock`）。stale 応答は generation gate
    で破棄（T01）。
  - ページネーション：cursor、first 1..30、ID による重複除去、append の
    成功 / 失敗。
  - 空 Saved + 空 query は通信しない（spec §05）。
- `StoryFeature`（S02）同モジュール。save ボタンは `enabled / busy /
  disabled`。disabled タップは no-op。解除後も story / status はそのまま
  （T02 の「本文は閉じない」）。
- `StoriesView` / `StoryView`：search + Picker + card / skeleton / failed
  / no-matching / empty-saved / loaded / loadingMore / appendFailed の
  SwiftUI 実装。英語文言のみ。
- `StoriesFeature.Path` に `StoryFeature` を乗せ、`savedIDsChanged` で
  パス上の `StoryFeature` の save 状態を同期。
- `AppFeature` にお気に入りの調停器を追加：favorites 状態機械（loading /
  ready / failed / corrupted）、`isSavingFavorite` でシリアライズ。
  起動 .task で `favoritesClient.load`。子からの `delegate.toggleFavorite`
  を受けて save し、StoriesFeature に savedIDs を反映。
- `AppView`：Stories タブが本物の `StoriesView` に差し替わり、起動時に
  `store.send(.task)` でお気に入りをロード。
- `scripts/check-english.sh` を perl 版に置換：doc コメント内の
  日本語は許容、文字列リテラルの日本語だけ落とす。H2 を再確認済み。
- Fixture T06 lock-in：`FixturePaginationTests` 11 件（first=2 の 1〜2
  ページと cursor、retry 冪等、empty query、`%` / `_` リテラル、ids=[]、
  未知 ID 無視、query ∩ ids、first=0 / first=huge の clamp）。
- `StoriesFeature/Previews.swift` に 7 つの `#Preview`：loaded / rain
  saved / loading / failed / no-matching / append-failed / saved-empty。
  DEBUG & UIKit 下でだけコンパイル。
- Build：`xcodebuild -scheme KanazawaWalk-Fixture ... -skipMacroValidation
  build` 成功。Tests：`swift test` 合計 39 件合格。

## 作業中（ファイルと残り）

なし（P2 範囲として）。

## 不合格・未実行（理由、再開コマンド）

- **UI E2E / 再起動 T02**：XCUITest が未整備。Reducer レベルでは
  StoryFeatureTests で「save → unsave でも story 維持」を確認済み。
  端末往復の確認は P3 の verify-ui 整備と合わせて実施。
- **T03 の「保存の読込失敗」**：file-IO 失敗を注入するテストは未実装
  （actor は throws するが OS 側で安定して起こせないため）。`FavoritesClient`
  の契約として `load throws` は型レベルで保証済み。
- **Stories Live テスト（T07）**：P4 まで保留。
- **スナップショットテスト未導入**（P3 で swift-snapshot-testing 導入）。
- **実機 / Simulator 起動確認未実施**（P3 で実行）。
- **Figma 未着手**（人の確認待ちのまま）。

## 人の回答待ち

- Figma の populate 依頼（P1 から継続）。
- Preview や Simulator で Stories タブの挙動確認（T01/T01b 体感、
  Saved 空の案内、失敗状態の Try again）。

## 次の担当者がはまりそうな点

- `StoriesFeature.State.selectedScope`：名前は `scope` でなく
  `selectedScope`。SwiftUI Bindable 経由で State.scope を取ると
  Store.scope(state:action:) と衝突するため。
- `@Reducer enum Path` の Equatable は `extension Path.State: Equatable
  {}` で明示（TCA 1.25+ の新形式）。
- `FavoritesClient.liveValue` は毎回新しい actor。テストは `.live(fileURL:)`
  ファクトリで一時ディレクトリを渡す。
- `check-english.sh` は perl 版なので awk/sed/BSD の挙動には依存しない。
- Preview はすべて `DEBUG && canImport(UIKit)` 配下。`ImmediateClock` を
  dependencies に注入してデバウンスをゼロにしている。
