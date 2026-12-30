# STATE

更新：2026-12-30 (JST) / branch `main` / HEAD `bdf7164`

## 現在のフェーズと次の1手

**P3 完了（Figma と Simulator 目視確認のみ未）。** 次は P4（Apollo をつないで
T07・T10）、またはレーン B（バックエンド）の開始。開始文は §10 の P4 または
レーン B 行を新しい会話で送る。

## 完了（P3）

- **ItinerariesFeature**（I01 + I02）新規モジュール。list は totalMinutes 昇順
  （同値は ID 昇順）。I02 から PlaceFeature（`showsRelatedStories=false`）に
  push。Back で同じ行に戻る。T05 を TestStore でロック。
- **Fixture `now` 注入**：`ContentClient.fixture(now:)` ファクトリで
  `endsAt <= now` のイベントを `home.picks` と `places(.events)` から除外。
  `place(id:)` は終了後も返す（UI の「This event has ended.」表示用）。T09
  を 3 ケースで実証（lights の終了 -1 秒 / 終了ちょうど / +1 日）。events
  一覧は startsAt 昇順 + ID 昇順。
- **ExploreFeature 拡張**：E01 のヒーロー + 5 カテゴリタイル（2 列 + 5 番目
  全幅）+ Editor's Picks 横スクロール + Stories / Itineraries 2 本のバナー。
  カテゴリタップは Explore 自身の StackState で E02 → E03。バナータップは
  `delegate.openStoriesTab` / `.openItinerariesTab` を発行。E02
  （CategoryListFeature）が独立の Reducer として分離され、
  `delegate.placeTapped` で E03 を親に push させる。
- **AppFeature 横断遷移**：新タブ `.itineraries`（Real `ItinerariesView`）。
  Explore の 2 本の delegate を受け、対象タブの `path` を空にして
  `selectedTab` を切り替える（§04 rule 2 "See all とバナーはパスを空に"）。
- **T04**：5 カテゴリを順に push / load / assert / pop する TestStore。
  各カテゴリの `PlaceID` 集合が期待どおりで、他カテゴリと混ざらない。
- **T08 の自動化可能な部分**：英語漏れ（`scripts/check-english.sh`）、
  タブ跨ぎ（`CrossTabDelegateTests`）、カードと save ボタンの分離
  （既存 PlaceFeature / StoryFeature テスト）、画像欠損のフォールバック
  コードパス（`KWImage.exists`）。VoiceOver / 最大文字 / Dark / 日本語ロケール
  は Simulator と Snapshot/UI test が必要なので保留。
- Build：`xcodebuild -scheme KanazawaWalk-Fixture ... -skipMacroValidation
  build` 成功。Tests：`swift test` 合計 **49 件合格**（Domain 7 / Clients 6
  / Fixtures 21 / Place 2 / Stories 6 / Itineraries 2 / Explore 3 / App 2）。

## 作業中（ファイルと残り）

なし（P3 範囲として）。

## 不合格・未実行（理由、再開コマンド）

- **UI 層の実機 / Simulator 確認**：Figma のレビュー資料として全画面の
  Light / Dark / 最大文字のスクリーンショットが必要。P4 で
  swift-snapshot-testing を導入する時点で実施。
- **Reduce Motion 下の T04 ジェスチャ差替え**：仕様通り「クロスフェードに
  替える」実装は `GalleryFeature` に未実装。P4 以降。
- **T07 / T10**：Apollo Live と Live/Fixture の等価性は P4 で。
- **Figma**：populate 未着手（P1 からの持ち越し）。
- **H1 / H4 / H5**：規定の defect-injection 式テストを docs/testing に
  仮置き。実装は後続フェーズで。

## 人の回答待ち

- 全画面の視覚確認（Fixture scheme を Simulator で起動して Explore / Stories
  / Itineraries の 3 タブを回遊）。
- Figma を populate するか / 書き込み可能な MCP を用意するか。

## 次の担当者がはまりそうな点

- `ExploreFeature.Path` と `ItinerariesFeature.Path` はそれぞれ別の
  NavigationStack。横断は AppFeature の delegate 分岐でのみ行う（spec §04
  rule 2）。
- `ContentClient.fixture` は property で後方互換、`fixture(now:)` が
  ファクトリ。テストで clock を動かすときは `fixture(now:)` を直接注入。
- `AppFeature.State.itineraries` の `path` も rule 2 でリセットされる。
  rule 2 は Stories や Itineraries の search / filter は保持する。
- `check-english.sh` は perl 版、BSD sed 依存はしない。
- PlaceCategory enum の `.events` は fixture 時刻でフィルタされる。スナップ
  ショットテスト導入時は `fixture(now:)` の時刻を明記して固定すること。
