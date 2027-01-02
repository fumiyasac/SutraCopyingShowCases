# STATE

更新：2026-12-31 (JST) / branch `main` / HEAD `3442c68`

## 現在のフェーズと次の1手

**P5 handoff + 追い込み済み。** 残っているのは Figma populate と、拡張可能
なのに現時点では Explore しか用意していない snapshot ベースライン拡充、
プロダクション Live URL の Info.plist 注入。Simulator での手動 QA も人の
作業として残る。

## P5 追い込みで入れたもの

- **GalleryView が Reduce Motion で cross-fade**（T04 §07 "Reduce Motion:
  どちらもクロスフェードに替える"）。`@Environment(\.accessibilityReduceMotion)`
  が true の時は TabView(.page) を使わず、`.transition(.opacity)` と
  Prev/Next ボタンに切り替わる。閉じた後の index は変わらないので
  既存の gallery test は影響なし。
- **AppFeature から Fixtures 依存を除去**。
  その後 Xcode Build が「`No such module 'Fixtures'`」で失敗したため、
  App xcodeproj の product dependency に Fixtures を明示追加して修正。
  **注意**：`#if DEBUG import Fixtures` の仕組みで Release の実行経路は
  Fixtures に触れないものの、SPM 製品は丸ごとリンクされるため Release
  バイナリには Fixtures のシンボルが依然として残る（下記「未実行」参照）。
- **H4 の reducer-level ドロップテスト**を StoriesFeatureTests に追加。
  世代の古い `firstPageResponse(.success/.failure)` を直接送って state が
  動かないことを assert。gate を削除すると実際に fail することを defect
  injection → 復旧の順で両方向確認済み。
- **swift-snapshot-testing を導入**。`ExploreSnapshotTests` 3 本
  （Light / Dark / xxxLarge Dynamic Type）が iPhone 13 Pro レイアウトで
  レンダ、`__Snapshots__/` の PNG と diff。`make verify-ui` を `xcodebuild
  test -only-testing:SnapshotTests` に差し替えて再現できる。
- **README に Figma URL と docs index**。`docs/design.md` の Figma 行も
  node-id 付きで更新。
- **backend GraphiQL**：Debug ビルドの `GET /graphql` が GraphiQL 3 の HTML
  を返し、ブラウザでスキーマ探索できる。POST の挙動は不変。
- 5 件の P5 follow-up 中 4 件（T04 Reduce Motion, Release Fixtures 除去,
  H4, T08 start）完了。Figma populate のみ継続保留。

## アプリアイコン（2027-01-02）

- `AppIcon.appiconset` に Light / Dark / Tinted の 3 枚を設定。原本 SVG と
  差し替え手順は `docs/assets.md` の "App icon"。
- **未実行**：Xcode ビルドと Simulator 表示（Linux で作業したため）。
  再開コマンド：`make build`。

## §11 完了の定義（2026-12-31 時点の最新）

| 項目 | 状態 | 根拠 / 未達理由 |
|---|---|---|
| 新規チェックアウトから README だけで Fixture / Live 両方起動 | ✅ | Fixture: `xcodebuild ... build && xcrun simctl ...` を README に。Live: `make dev && make seed`。 |
| T01〜T10 と H1〜H7 が traceability から辿れる | ✅ 大部分 | T01 / T01b / T02(reducer) / T03 / T04(5カテゴリ + 庭園 + **Reduce Motion**) / T05 / T06 / **T07** / T08(自動化部分 + **snapshot Explore**) / T09 / T10 ✅ · T08 端末側 QA（VO・ja_JP locale）🕒 · H1 / H2 / H3 / **H4** / H6 / H7 ✅ · H5 🕒。 |
| 20 写真採用済み、仮画像ゼロ、alt + 出典あり | ✅ | `docs/assets.md`。 |
| 編集可能な Figma URL + 主要 Frame を design.md に、実際に開いて確認 | 🕒 | populate 未着手（書き込み可能 MCP 不在）。URL は README / design.md に掲載済み。 |
| README / `architecture.md` / `design.md` / `testing.md` / `assets.md` / `decisions.md` が現在のコードと一致 | ✅ | P5 handoff 時に全同期。 |
| Release 成果物に Fixture / 起動引数処理 / HTTP / 秘密情報を含めない | ⚠️ 大部分達成 | `#if DEBUG` で launch-arg / Fixture **の実行経路** を切り離し、production URL は Info.plist key `KanazawaAPIEndpoint` で注入予定。残課題：Xcode Build を通すため App target が Fixtures を product dep として宣言しており、Release の `nm` 検査で約 800 件の Fixtures シンボルが残る。実行経路からは到達不可能だが、シンボル完全除去には Debug-only の中間 SwiftPM target 分割が必要（P5 新 follow-up）。 |
| 既知の制約と v1 不採用項目が書かれている | ✅ | README 末尾 + 本 STATE.md。 |

## 完了 ID 一覧（P0〜P5 + 追い込み）

- P0: 移行 + ハーネス, 共有 Scheme, H2/H6/H7
- P1: SDL, fixtures/content.json + check-content, Domain / DesignSystem /
  Clients / Fixtures / Gallery / Place / Explore / AppFeature スケルトン
- P2: FavoritesClient (T03), StoriesFeature (T01/T01b), StoryFeature (T02
  reducer), Fixture T06, Previews
- P3: ItinerariesFeature (T05), Fixture clock (T09), ExploreFeature 拡張
  + T04 5-category, AppFeature 横断遷移 (T08 part)
- P4: GraphQL operations + Apollo codegen, Infrastructure LiveContentClient
  / LiveMapper, T10 パリティ, KANAZAWA_LIVE 配線
- lane B: Go バックエンド（vektah/gqlparser + MySQL 8.4 + Docker + 15 Go
  tests）, API 側 T06 / T09 / N+1 / 冪等 / BAD_USER_INPUT
- P5 handoff: README / architecture / assets / decisions / testing /
  traceability, H1 / H3 実測, Release hygiene (`#if DEBUG`)
- P5 追い込み: T04 Reduce Motion, Release Fixtures 完全除去, H4 reducer
  test, T08 snapshot Explore baselines, GraphiQL

## 不合格・未実行（理由と再開手順）

- **T08 端末側 QA 自動化**：Explore しか baseline 化していない。Stories
  (list / detail) / Itineraries (list / detail) / Place / Gallery も同じ
  パターンで追加可能（`ExploreSnapshotTests` をコピーしてスコープ・構成を
  変える）。VoiceOver assertions は snapshot 外。
- **H5**（reviewer が cancel ID 二重検知）🕒：候補差分が無い。
- **Figma populate** 🕒：書き込み可能 MCP か人の作業。
- **プロダクション Live URL**：Info.plist key `KanazawaAPIEndpoint` に
  実 URL を deploy 時に入れる（コード側の gate は既にある）。
- **Release からの Fixtures シンボル完全除去** ⚠️：Xcode Build を通すため
  App target が Fixtures を product dep として宣言している。`#if DEBUG`
  で経路は切れているが SPM 製品は丸ごとリンクされるため Release にも
  Fixtures の静的データとクラスが残る。完全除去には (a) Debug-only
  の中間 SwiftPM target を切って `.fixture` 参照をそこに閉じ込める、
  または (b) Xcode の link phase で configuration-conditional 除外、
  どちらかが必要。

## 次の担当者がはまりそうな点

- **App Xcode target の Fixtures 依存**：`SutraCopyingShowCasesApp.swift`
  が `#if DEBUG import Fixtures` を持っているため、xcodeproj の
  `packageProductDependencies` と Frameworks phase の両方に Fixtures
  を入れている（`project.pbxproj` の `DE71A1B22D9FE28100F313DD` /
  `DE71A1B32D9FE28100F313DD`）。Package.swift の `AppFeature.target` から
  Fixtures を外しているので、「App 自体が直接 Fixtures にリンクする」が
  single source of truth。これを再度外すときは SPM 側と xcodeproj 側の
  両方を直すこと。
- `make verify-ui` は iPhone 17 Pro iOS 26.2 Simulator が必須。別の
  Simulator を使うと snapshot が diff する可能性がある（device config を
  変更するか、baseline を再 record）。
- swift-snapshot-testing の tests は `xcodebuild test -scheme
  iOSApplication-Package -only-testing:SnapshotTests` 経由でのみ実行可。
  `swift test` は `canImport(UIKit)` ガードでスキップされる。
- `assertSnapshot` でビューが skeleton ばかりになる時は、`state.status`
  と `state.home` 等を事前に populate してから Store を構築する（`.task`
  は snapshot レンダーでは走らない）。
- GraphiQL は Debug のみ。Release では GET /graphql は 405 のまま。
- `make graphql-codegen` は `--disable-sandbox` 必須（Makefile 内蔵）。
- `apollo-ios-cli` は `.gitignore`。CLI は `make graphql-codegen` で取得。
- `make test-api` はホストに Docker が要る。Go は不要。
- Live scheme の `KANAZAWA_API_URL` 既定は 4001。別ポート時は scheme XML
  か env で上書き。
- TCA 1.25+ の `@Reducer enum Path` は `extension Path.State: Equatable
  {}` を明示する。
- `swift test` を macOS で走らせるため legacy Extensions は `#if
  canImport(UIKit)` で囲んである。
