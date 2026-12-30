# Kanazawa Walk

英語の金沢旅行者向け iOS アプリ（SwiftUI + TCA）と、Go / gqlparser / MySQL 8.4
バックエンド。仕様の正本は [`docs/spec/KanazawaWalk-Master.md`](docs/spec/KanazawaWalk-Master.md)。

## 主要画面

iPhone 13 Pro レイアウト、Fixture データ、`make verify-ui` の
snapshot ベースラインから。詳細は
[`iOSApplication/Tests/SnapshotTests/__Snapshots__/`](iOSApplication/Tests/SnapshotTests/__Snapshots__/)。

| Explore (Light) | Explore (Dark) | Explore (Dynamic Type xxxLarge) |
|---|---|---|
| <img src="iOSApplication/Tests/SnapshotTests/__Snapshots__/ExploreSnapshotTests/exploreLight.explore-light.png" width="220"> | <img src="iOSApplication/Tests/SnapshotTests/__Snapshots__/ExploreSnapshotTests/exploreDark.explore-dark.png" width="220"> | <img src="iOSApplication/Tests/SnapshotTests/__Snapshots__/ExploreSnapshotTests/exploreXxxLarge.explore-xxxLarge.png" width="220"> |

| Stories (Light) | Stories (Dark) | Itineraries (Light) | Itineraries (Dark) |
|---|---|---|---|
| <img src="iOSApplication/Tests/SnapshotTests/__Snapshots__/StoriesSnapshotTests/storiesLight.stories-light.png" width="200"> | <img src="iOSApplication/Tests/SnapshotTests/__Snapshots__/StoriesSnapshotTests/storiesDark.stories-dark.png" width="200"> | <img src="iOSApplication/Tests/SnapshotTests/__Snapshots__/ItinerariesSnapshotTests/itinerariesLight.itineraries-light.png" width="200"> | <img src="iOSApplication/Tests/SnapshotTests/__Snapshots__/ItinerariesSnapshotTests/itinerariesDark.itineraries-dark.png" width="200"> |

P5 の Simulator 実機確認（Live backend を叩いた分を含む）は
[`docs/handoff-screens/`](docs/handoff-screens/) にも置いてあります。

## 関連リンク

- **Figma**: [Kanazawa Walk — iOS 26](https://www.figma.com/design/RSM88BlEJCcVGaO3PzPoxy/Kanazawa-Walk-%E2%80%94-iOS-26?node-id=12-5)
  （populate 未着手。トークン・寸法・対応表は [`docs/design.md`](docs/design.md) が正本）
- **デザイン**: [`docs/design.md`](docs/design.md)
- **アーキ**: [`docs/architecture.md`](docs/architecture.md)
- **意思決定**: [`docs/decisions.md`](docs/decisions.md)
- **合格シナリオ**: [`docs/traceability.md`](docs/traceability.md)
- **ハーネス自己試験**: [`docs/testing.md`](docs/testing.md)
- **現状**: [`docs/STATE.md`](docs/STATE.md)

## クローン直後に必要なもの

- **macOS** + **Xcode 27.2 以上**（iOS 26 Simulator が入っていること）
- **Docker Desktop**（または Colima 等。バックエンドの起動と `make test-api` で使う）
- **Git**、**bash**、**perl**（macOS 標準で揃う）
- Go はホストに不要（テストは Docker 内で実行）

## ざっと動かす

### 1. Fixture 版の iOS（ネットワーク不要）

```sh
open iOSApplication/App/SutraCopyingShowCases.xcodeproj
# Xcode で `KanazawaWalk-Fixture` スキームを選択 → Run
```

または CLI から：

```sh
xcodebuild -scheme KanazawaWalk-Fixture \
  -project iOSApplication/App/SutraCopyingShowCases.xcodeproj \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.2' \
  -skipMacroValidation build
```

Fixture 版はバックエンドを一切必要とせず、`fixtures/content.json` を同梱して
起動する。保存先は Simulator の `Application Support/KanazawaWalk/favorites.json`。

### 2. Live 版の iOS（バックエンド起動後）

```sh
make dev     # MySQL 8.4.6 + migrate + seed + API を :4001 に docker compose で起動
curl http://localhost:4001/healthz   # {"status":"ok"} を確認
```

Xcode で `KanazawaWalk-Live` スキームを選択して Run。スキームの env は
`KANAZAWA_LIVE=1` と `KANAZAWA_API_URL=http://localhost:4001/graphql` に設定済み。
別ポートを使いたいときは scheme を書き換えるか、ターミナルから
`KANAZAWA_API_URL=http://localhost:5001/graphql xcodebuild ...` のように上書きする。

バックエンドを停める：

```sh
make down         # ボリュームは残す
make reset-db     # 破壊的。'RESET' を typing で確認
```

## よく使うコマンド

| 用途 | コマンド |
|---|---|
| L0（整形・依存・SDL・fixture・英語漏れ） | `make verify-fast` |
| iOS 単体テスト（Swift Testing / TestStore 52 本） | `swift test --package-path iOSApplication` |
| iOS Simulator ビルド | `xcodebuild ... -skipMacroValidation build` |
| バックエンド Go テスト（Docker 内） | `make test-api` |
| iOS Apollo codegen 再実行 | `make graphql-codegen` |
| バックエンド起動 / seed / 停止 | `make dev` / `make seed` / `make down` |

Fixture と Live を切り替える 2 本の共有スキーム（`KanazawaWalk-Fixture` /
`KanazawaWalk-Live`）は `iOSApplication/App/SutraCopyingShowCases.xcodeproj/
xcshareddata/xcschemes/` 配下。

## ディレクトリ地図

```
graphql/
  schema.graphqls        SDL（iOS と Go で共有する唯一の契約）
  operations/*.graphql   Apollo 用のクエリ
fixtures/
  content.json           MySQL seed と iOS Fixture の単一ソース
iOSApplication/          Swift Package（iOS 26, Swift 6）
  Sources/
    Domain/ DesignSystem/ Clients/ Fixtures/
    GalleryFeature/ PlaceFeature/
    StoriesFeature/ ItinerariesFeature/ ExploreFeature/
    AppFeature/ Infrastructure/
    GraphQLAPI/          Apollo codegen（ネスト SPM パッケージ）
  App/                   Xcode プロジェクト
  Tests/                 Swift Testing / TestStore
  apollo-codegen-config.json
backend/                 Go サービス（MySQL 8.4 + gqlparser executor）
  cmd/{api,migrate,seed}/
  internal/{clock,search,graph,repo,httpx}/
  migrations/ seed/
  docker-compose.yml docker-compose.test.yml Dockerfile
  README.md              バックエンド固有の起動手順
docs/
  STATE.md               現在地（毎フェーズ更新）
  decisions.md           D-01..D-08 と lane B の D-新 1..3
  architecture.md        モジュール依存の規則
  design.md              デザイントークンと Figma 状態
  assets.md              写真 20 点の採用記録
  testing.md             H1..H7 と主要シナリオの最新結果
  traceability.md        T01..T10 → テスト名 → 証拠
  spec/                  仕様正本
scripts/
  check-english.sh       日本語文字列リテラル検出（L0）
  check-sdl.sh           SDL 構造チェック（L0）
  check-content.py       fixtures/content.json 検査（L0）
  check-deps.sh          Feature モジュール相互 import 禁止（L0）
  hooks/                 Claude Code の PreToolUse / Stop hook
```

## 既知の未着手（spec §11 の未完了項目）

- **Figma** が populate されていない（書き込み可能な MCP が無いため）。
  トークン・寸法・対応表は `docs/design.md` に正本として残してある。
- **Reduce Motion 下の T04 サブケース**：GalleryFeature でクロスフェード
  切替が未実装。
- **Snapshot / UI テスト**：導入見送り。`make verify-ui` は未整備。
- **T07 Live E2E 自動実行**：バックエンドを起動した状態での
  `xcodebuild test` は手動実行（`docs/STATE.md` 末尾に手順）。

## 連絡

意思決定の履歴は `docs/decisions.md`、合格シナリオの最新状況は
`docs/traceability.md`、全体のスナップショットは `docs/STATE.md`。
