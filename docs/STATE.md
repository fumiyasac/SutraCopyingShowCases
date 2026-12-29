# STATE

更新：2026-12-30 (JST) / branch `main` / HEAD `43e2ed0`

## 現在のフェーズと次の1手

**P0 完了。** 次は P1（契約と設計）。開始文は `docs/spec/KanazawaWalk-Master.md` §10 の
P1 行を新しい会話で送る。

## 完了（P0）

- `docs/spec/` に Master / Assets.md / Assets.json を配置。
- ルート `.gitignore` 追加、`.DS_Store` の追跡停止。
- §03 ベースラインの照合と記録、`docs/decisions.md` に D-01〜D-08 を転記。変更前
  ビルド成功（`generic/platform=iOS Simulator`）。
- Package.swift を tools 6.2 / `.iOS(.v26)` に。既存 target は `legacySwift`
  (SwiftLanguageMode `.v5`) で据え置き。xcodeproj の
  `IPHONEOS_DEPLOYMENT_TARGET` を 26.0 に、`TARGETED_DEVICE_FAMILY` を `"1"` に。
- `AppDelegate` のグローバル外観設定を削除（D-08）。
- TCA を 1.25..<2.0（trait `ComposableArchitecture2Deprecations`）、Apollo iOS を
  2.0..<3.0 に。実解決 TCA 1.27.1 / Apollo 2.6.0。`GraphQLClient` と
  `ApolloClientExtension` を削除、Apollo 2.x の到達を確認する `Placeholder.swift`
  を追加。`App/apollo-ios-cli`（11 MB）を削除。`Package.resolved` を SwiftPM
  標準位置（`iOSApplication/Package.resolved`）に集約。
- ハーネス：`AGENTS.md` / `CLAUDE.md` / `.claude/settings.json` / 3 Subagent /
  `scripts/hooks/*.sh` / `scripts/review-key.sh` / `scripts/check-english.sh` /
  `scripts/check-deps.sh` / `Makefile` / `docs/traceability.md` / `docs/testing.md`。
- H2 / H6 / H7 を実行・記録（`docs/testing.md`）。H1 / H3 / H4 / H5 は該当モジュール・
  データの到来待ち（P1+）。
- 共有 Scheme `KanazawaWalk-Fixture` / `KanazawaWalk-Live` を追加。それぞれ
  Build / Test / Launch / Profile / Archive と launch args + env を保持。
  Fixture scheme の `xcodebuild build` が iOS 26 Simulator SDK で成功。

## 作業中（ファイルと残り）

なし（P0 として）。

## 不合格・未実行（理由、再開コマンド）

- L1 の単体テスト：テスト target がまだ空（テストソース 0）。P1 で Reducer 用の
  Swift Testing / TestStore を追加した時点で有効化。再開：`make verify`。
- L2 UI、L3 Live：仕様通り P3 / P4 まで保留。
- H1 / H3 / H4 / H5：該当モジュール・データ待ち。

## 人の回答待ち

- なし。

## 次の担当者がはまりそうな点

- 既存 target（AppFeature / Common / Extensions / Infrastructure）は Swift 5 言語
  モード固定。新規モジュール追加時は `legacySwift` を付けない（Swift 6 既定）。
- `scripts/hooks/before-stop.sh` は `origin/main` を基準にする。基準ブランチが
  違う場合は `REVIEW_BASE` を環境変数で渡す。
- 新規 Swift 文字列に日本語を入れると L0 で落ちる（`scripts/check-english.sh`）。
  コメントは可。日本語が必要な user-facing 文字列は存在しない（アプリ文言は英語、
  §04）。
- 共有 Scheme の launch args / env（`-KanazawaFixture`, `KANAZAWA_FIXTURE`,
  `KANAZAWA_LIVE`）を実際に読む側は P1 で Debug-only の起動処理として追加する。
