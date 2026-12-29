# STATE

更新：2026-12-29 (JST) / branch `main` / HEAD `2a2dfe5`

## 現在のフェーズと次の1手

**P0 移行とハーネス** を進行中。次の1手は Package.swift のツールチェーン/最低OS引き上げ（D-04, D-05）。

## 完了（ID）

- docs/spec/ 配置（Master, Assets.md, Assets.json）
- ルート `.gitignore` 追加、`.DS_Store` の追跡停止
- §03 ベースラインの照合と記録、`docs/decisions.md` に D-01〜D-08 を転記
- 変更前ビルド（`xcodebuild -scheme SutraCopyingShowCases -destination 'generic/platform=iOS Simulator'`）の成功を確認。ログは `artifacts/baseline/build-before.txt`

## 作業中（ファイルと残り）

P0 残タスク（順序）：

1. `iOSApplication/Package.swift` を tools 6.2 / `.iOS(.v26)` へ。
2. `SutraCopyingShowCases.xcodeproj` の `IPHONEOS_DEPLOYMENT_TARGET`、`SWIFT_VERSION`、`TARGETED_DEVICE_FAMILY` を更新。
3. TCA 1.25+、Apollo 2.x へ版を上げる。`GraphQLClient` と `ApolloClientExtension` を置換。既存 Fetch/callback 版は削除。
4. 共有 Scheme `KanazawaWalk-Fixture` / `KanazawaWalk-Live` を Test アクション付きで追加。
5. `AppDelegate` のグローバル外観設定を外す。
6. ハーネス骨子：`AGENTS.md`, `CLAUDE.md`, `.claude/`, `scripts/`, `Makefile`, `docs/traceability.md`。
7. ハーネス自己試験（H2 / H6 / H7）。

## 不合格・未実行（理由、再開コマンド）

- 変更後ビルド：未実行。再開は `xcodebuild -scheme SutraCopyingShowCases -project iOSApplication/App/SutraCopyingShowCases.xcodeproj -destination 'generic/platform=iOS Simulator' build`。
- `make verify-fast`：未整備。P0 の #6 で作る。
- H1〜H7：未実行。P0 の #7 で確認。

## 人の回答待ち

- なし（Figma・アセットは提供済み）。

## 次の担当者がはまりそうな点

- `App/Package.swift` は空の placeholder で tools-version 行がない。編集対象は常に `iOSApplication/Package.swift`。
- 既定の Scheme（AppFeature, Common, Extensions, Infrastructure, SutraCopyingShowCases）は personal（共有ではない）。P0 の #4 で `KanazawaWalk-Fixture` / `KanazawaWalk-Live` を共有 Scheme として追加する。
- `App/apollo-ios-cli` は約11MBのバイナリで Git に入っている。Apollo 2.x に移った後、参照が無いことを確認して削除。CLI は `swift package apollo-cli-install` で取り直す。
- `Package.resolved` の実解決版（TCA 1.19.0 など）は Package.swift の宣言下限とずれている。版上げ後に `swift package update` で揃える。
