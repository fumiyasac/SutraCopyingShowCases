# STATE

更新：2026-12-31 (JST) / branch `main` / HEAD `5151d62`

## 現在のフェーズと次の1手

**P5 ほぼ完了。** 残っているのは「人の確認」系と、仕様通りに実測するには
ホスト環境の整備が必要な項目（Figma populate、Docker + バックエンド起動、
実機 / Simulator 目視、Reduce Motion 動作、Snapshot / XCUITest 整備）。
下の §11 チェックリストに各項目の根拠を書いた。

## P5 で入れたもの

- `README.md`：新規チェックアウト用のクイックスタート（Fixture / Live /
  バックエンド）、make コマンド一覧、ディレクトリ地図、未着手リスト。
- `docs/architecture.md`：iOS モジュール依存グラフと機械強制される 3 規則、
  各 target の責務、バックエンドの layout と起動チェーン。
- `docs/assets.md`：採用済み 20 写真 + 2 バナーの出典・alt・用途テーブル。
  仮画像は残っていない。
- `docs/decisions.md`：D-新 1〜3（gqlparser 採用 / port 3316・4001・
  Docker 内 `go test`）を追記。
- `docs/testing.md`：H1 / H3 を P5 で実測（検出 → 復旧）、H4 / H5 は
  率直に 🕒 のまま記録。
- `docs/traceability.md`：P5 の全緑実測（52 tests / L0 / 両スキーム build
  成功）を記録。
- `SutraCopyingShowCasesApp.swift`：Fixture / launch-arg 経路を
  `#if DEBUG` で囲い、Release は `Info.plist` の `KanazawaAPIEndpoint` を
  読む Live クライアント固定にした。

## §11 完了の定義（P5 時点の状況）

| 項目 | 状態 | 根拠 / 未達理由 |
|---|---|---|
| 新規チェックアウトから README だけで Fixture / Live 両方起動 | ✅ (Fixture) / ⚠️ (Live) | Fixture は `xcodebuild -scheme KanazawaWalk-Fixture ... build` → Run だけで動く。Live は Docker + `make dev && make seed` が前提で、README に手順を明記済み（ホストに Docker が入っていれば README だけで足りる）。 |
| T01〜T10 と H1〜H7 が全合格して `docs/traceability.md` から証拠を辿れる | ⚠️ 大部分達成 | T01 / T01b / T02(reducer) / T03 / T04(5カテゴリ + 庭園) / T05 / T06 / T08(part) / T09 / T10 ✅ · T04(Reduce Motion) / T07(backend 起動要) / T08(VO・Dynamic Type・Dark・ja_JP) 🕒 · H1 / H2 / H3 / H6 / H7 ✅ · H4 / H5 🕒。すべて `docs/traceability.md` から検索可能。 |
| 20 写真採用済み、仮画像ゼロ、alt + 出典あり | ✅ | `docs/assets.md`。source: ユーザー提供 (2026-12-29)。 |
| 編集可能な Figma URL + 主要 Frame リンクを `docs/design.md` に、実際に開いて確認 | 🕒 | Figma 書き込み可能な MCP が無いため populate 未着手。`docs/design.md` に URL とトークン・寸法・対応表を正本として残し、未完了ステータスを明示。 |
| README / `architecture.md` / `design.md` / `testing.md` / `assets.md` / `decisions.md` が現在のコードと一致 | ✅ | P5 でまとめて同期。lane B 分（D-新 1〜3）も反映。 |
| Release 成果物に Fixture / 起動引数処理 / ローカル HTTP / 秘密情報を含めない | ⚠️ 大部分達成 | `SutraCopyingShowCasesApp` は `#if DEBUG` で Fixture 経路と ProcessInfo 読みを隔離済み。Release は Info.plist の URL で Live 固定。`NSAllowsLocalNetworking` は未定義（Debug-Live の Simulator で http://localhost が動くのは Simulator 側の例外のため Release に残らない）。**残る 1 点**：`AppFeature.target` が今も `Fixtures` に依存しているため、Fixtures のコードは Release にもリンクされる（switch 経路は実行されない）。モジュール分割の follow-up として記録。 |
| 既知の制約と v1 不採用項目が書かれている | ✅ | README の末尾と本 STATE.md。 |

## 完了 ID 一覧（P0〜P5 通し）

- P0: 移行 + ハーネス（AGENTS.md, CLAUDE.md, .claude/, scripts/, Makefile, docs/testing.md）, 共有 Scheme, H2 / H6 / H7 実証
- P1: SDL, fixtures/content.json + check-content, Domain / DesignSystem / Clients / Fixtures / GalleryFeature / PlaceFeature / ExploreFeature / AppFeature スケルトン, docs/design.md
- P2: FavoritesClient (T03), StoriesFeature (T01 / T01b), StoryFeature (T02 reducer), Fixture T06 lock, Previews
- P3: ItinerariesFeature (T05), Fixture clock T09, ExploreFeature 拡張 + T04 5カテゴリ, AppFeature 横断遷移 (T08 part)
- P4: GraphQL operations + Apollo codegen, Infrastructure LiveContentClient / LiveMapper, T10 パリティ, KANAZAWA_LIVE 配線
- **lane B**: Go バックエンド（vektah/gqlparser + MySQL 8.4 + Docker + 15 Go tests, API 側 T06 / T09 / N+1 / 冪等 / BAD_USER_INPUT）
- P5: 引き渡し文書一式 + H1 / H3 実測 + Release hygiene

## 不合格・未実行（理由と再開手順）

- **T07（Live E2E）** 🕒：`make dev && make seed && xcodebuild test -scheme
  KanazawaWalk-Live -destination 'platform=iOS Simulator,name=iPhone 17
  Pro,OS=26.2' -skipMacroValidation`。lane B はマージ済みなので残るは
  Docker 起動と実行のみ。
- **T04 Reduce Motion** 🕒：GalleryFeature にクロスフェード切替が未実装。
  `UIAccessibility.isReduceMotionEnabled` 相当のブランチを Reducer / View
  に追加する follow-up。
- **T08 の端末側**（VoiceOver / Dynamic Type 最大 / Dark / ja_JP locale）
  🕒：swift-snapshot-testing と XCUITest の導入が前提。`make verify-ui`
  を有効化する時点で実施。
- **H4**（generation gate 削除検知）🕒：現状の T01 は 300ms デバウンス
  しか検証していない。stale 応答を parked 配達するテストケースの追加が
  follow-up。試作は P5 で安定しなかったため意図的に本流から外した。
- **H5**（reviewer の cancel ID 二重検知）🕒：候補となる差分がまだない。
  実差分が出たタイミングで `.claude/agents/reviewer.md` を回す。
- **Figma populate** 🕒：書き込み可能な MCP か人の作業が必要。
- **Release の Fixtures 完全除去** ⚠️：`AppFeature.target` から
  `Fixtures` dep を抜く小リファクタが必要（Fixture 版 AppView preview
  用の配線を Debug-only にする）。

## 次の担当者がはまりそうな点

- `make graphql-codegen` は `--disable-sandbox` 必須（Makefile に内蔵）。
- `apollo-ios-cli` は `.gitignore`。CLI は常に `make graphql-codegen`
  経由で取得。
- `make test-api` はホストに Docker が要る。Go は不要（D-新 3）。
- Live スキームの `KANAZAWA_API_URL` は 4001 固定。別 port を使うときは
  scheme XML か環境変数で上書き。
- TCA 1.25+ の `@Reducer enum Path` は `extension Path.State: Equatable
  {}` を明示する必要がある。
- `swift test` を macOS で走らせるため `legacySwift` のレガシー Extensions
  は `#if canImport(UIKit)` で囲んである。
- `docs/decisions.md` の D-新 1〜3 は lane B のもの。P0 スペックの D-01〜
  D-08 とは別枠（P2 以降で追加した設計判断）。
