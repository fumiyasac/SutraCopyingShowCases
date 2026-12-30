# STATE

更新：2026-12-30 (JST) / branch `main` / HEAD `2473184`

## 現在のフェーズと次の1手

**P4 と lane B 完了。** T07 は backend を起動すれば実行可能（blocker 解消）。
次は P5（引き渡し準備）。

## 完了（lane B — Go バックエンド）

- `backend/` 一式：gqlgen を採らず `vektah/gqlparser/v2` ベースのハンドロール
  実行器。SDL（`graphql/schema.graphqls`）が唯一の契約。
- MySQL **8.4.6** pin、`utf8mb4_0900_ai_ci`、bind変数のみ、10 テーブル。
- `search.Normalize` は iOS `Domain.SearchTerm` と同じ 4 段階（NFC → trim →
  whitespace 圧縮 → lowercase → 100字 cap）。
- `clock.Now()` が `APP_NOW` を読む。cursor は `(publishedAt, id)` opaque。
- Seed は冪等（upsert + `fixtures/content.json` を読む）。
- `/graphql` + `/healthz`。port **4001**。`BAD_USER_INPUT` エラー分類あり。
- Docker + compose（開発用 + テスト用の 2 本）。
- Go 15 テスト合格の報告（Docker 内 `go test`）：T06 / T09 / N+1 ガード /
  seed 冪等 / BAD_USER_INPUT 3 subtests を含む。
- `Makefile` の `dev / seed / down / reset-db / test-api` を実装化。
  `reset-db` は typed `RESET` 入力を要求。`graphql-codegen` は iOS Apollo
  codegen のまま維持（backend は hand-roll）。

### lane B の意思決定（docs/decisions.md に後で記録）

- **D-新 1** gqlgen 不採用、`vektah/gqlparser/v2` によるハンドロール実行器
- **D-新 2** `.env.example` DB_PORT 既定 3316（3307 衝突回避）
- **D-新 3** `make test-api` は Docker 内で `go test` を実行（host に Go 不要）

## 完了（P4）

- `graphql/operations/*.graphql` を 7 本（+ fragments）定義。Place / Story /
  Itinerary ごとに list 用 slim と detail 用 full を分離（spec §06
  「一覧用と詳細用の operation を分け」）。
- `iOSApplication/apollo-codegen-config.json`（moduleType=swiftPackage）を
  配置。`make graphql-codegen` で以下を一発化：
  1. 無ければ `swift package apollo-cli-install`（--disable-sandbox 必須）
  2. `./apollo-ios-cli generate`
- 生成物を `iOSApplication/Sources/GraphQLAPI/` にネストした SwiftPM
  パッケージとして配置。30 ファイル、`Package.swift` が apollo-ios 2.6.0 を
  exact pin。iOSApplication の Package.swift から `.package(path:
  "Sources/GraphQLAPI")` で参照。
- `apollo-ios-cli` の 11 MB バイナリは `.gitignore` に追加して追跡しない。
- `Infrastructure` モジュールを本実装化：
  - `LiveContentClient.swift`：Apollo 2.x の URLSession ベース
    `RequestChainNetworkTransport` + `DefaultInterceptorProvider.shared` +
    `InMemoryNormalizedCache`。`run()` は Apollo 2.x の async fetch
    （`SingleResponseFormat`）を使用し、`URLError` を
    `LiveContentError.offline / .timeout / .server` に分類（spec §05）。
  - `LiveMapper.swift`：Apollo 生成 Fragment（PlaceSlim / PlaceFull /
    StorySlim / StoryFull / ItinerarySlim / ItineraryFull / PhotoFields）
    を Domain 型に写す。未知の enum は `.decoding` を throw、TravelMode の
    `.unknown` は nil に落とす。SPI の DataDict を避け、
    `.fragments.xxx` 経由で参照。
- `SutraCopyingShowCasesApp` が `KANAZAWA_LIVE=1` / `KANAZAWA_API_URL` を
  ProcessInfo から読み、Live / Fixture を切り替える。デフォルト URL は
  `http://localhost:4001/graphql`（4000 は他のローカルサーバーと競合しやすい
  ため）。
- `KanazawaWalk-Live` 共有スキームの Test / Launch アクションに
  `KANAZAWA_LIVE=1` と `KANAZAWA_API_URL=http://localhost:4001/graphql` を
  env で設定。
- **T10 パリティテスト**：`InfrastructureTests/LiveParityT10Tests`（3 件、
  `.serialized`）。URLProtocol stub で Apollo の HTTP を差し替え、Fixture と
  同じ shape の JSON を返して Live クライアントの出力を Fixture と比較。
  対象：`stories(query:"rain")`、`places(.sights)`、`place(unknown-id)`。
- Build / Tests：`xcodebuild -scheme KanazawaWalk-Fixture / -Live
  ...-skipMacroValidation build` 成功。`swift test` 合計 **52 件合格**
  （Domain 7 / Clients 6 / Fixtures 21 / Place 2 / Stories 6 /
  Itineraries 2 / Explore 3 / App 2 / **Infrastructure 3**）。

## 作業中（ファイルと残り）

なし（P4 範囲として）。

## 不合格・未実行（理由、再開コマンド）

- **T07（Live E2E）**：lane B（Go/gqlgen/MySQL）が未着手のため実施不能。
  再開条件：バックエンドが起動し、`http://localhost:4001/graphql` に
  Fixture 由来の seed が入っていること。手順：
  ```
  make dev        # docker compose up ≈ API + MySQL on :4001
  make seed       # seed fixtures/content.json
  xcodebuild test -scheme KanazawaWalk-Live \
    -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.2' \
    -skipMacroValidation
  ```
- **T04 Reduce Motion 分岐**：GalleryFeature にクロスフェード切替未実装。
- **Snapshot / UI テスト**：導入見送り。P5 の verify-ui で整備可。
- **Figma populate**：引き続き人の作業待ち。
- **cachePolicy の切替**：refresh / Try again で `.networkOnly` に切替える
  Feature レベルの配線は後続フェーズ。

## 人の回答待ち

- lane B バックエンドの開始を本会話で進めるか、別会話で開始するか。
- 全画面の視覚確認（P3 から持ち越し）。

## 次の担当者がはまりそうな点

- `make graphql-codegen` は `--disable-sandbox` が必要（Apollo プラグインが
  自身のパッケージディレクトリ外に書き込むため）。Makefile に組み込み済み。
- 生成物 `iOSApplication/Sources/GraphQLAPI/` は SwiftPM のネストパッケージ
  であり、`iOSApplication/Package.swift` から `.package(path:)` で参照。
  schema / operations を更新したら `make graphql-codegen` → コミット。
- `ContentClient.liveForTests(url: configuration:)` はテスト専用の
  URLSession 注入口。URLProtocol スタブと組み合わせると Apollo ネットワーク
  を丸ごと差し替えられる。
- `StubURLProtocol.stub` はグローバル。T10 の `@Suite(.serialized)` で
  直列化しているので新規テストもシリアル実行を前提にする。
- Apollo 2.x では `.case(.sights)` に `_spi(Internal)` が付いているので
  `GraphQLEnum(.sights)` と書く。Fragment 展開は `.fragments.xxx`。
- Live scheme のデフォルト URL は `localhost:4001`。ローカル設定で port
  が違うときは scheme の `KANAZAWA_API_URL` を書き換える。
