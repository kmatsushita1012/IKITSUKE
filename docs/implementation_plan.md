# IKITSUKE 実装計画

このドキュメントは「順番に実装して破綻しない」ためのチェックリスト。
設計変更が起きた場合は、まずここを更新してからコードを動かす。

## Phase 0: 土台（最優先）
- SQLiteDataの導入（`defaultDatabase` の依存注入）
- DB作成 + マイグレーション（Point/Entry/Tag/PointTag/NotificationConfig）
- 設定（UserDefaults）
  - 通知半径（デフォ100m）
  - 再Enter間隔（デフォ1時間）
  - 再Enter離脱距離（デフォ1km）
  - 通知ON最大数（20）
- 課金境界（`PurchasesClient`）
  - いったんMock（無課金でも全部OK）で実装し、UI/ロジックから切り離す
- DataStore命名の統一（例: `PointsDataStore`）
  - SQL直書きではなく、SQLiteData/StructuredQueries/GRDB QueryInterface のいずれかで実装（ORM）

## Phase 1: 画面の骨格（MVP）
- 画面構成はタブにしない
  - Map（メイン）
  - Notifications（通知ON地点の管理）
  - Settings（共通設定/タグ編集）
- 遷移はMap画面のボタン（左上など）から行う

## Phase 2: Map（UIViewRepresentable）
- SwiftUIの`Map`は使わず、`UIViewRepresentable`で`MKMapView`をラップする
- 地図は全面表示（地図+リストの2分割はしない）
- 追加
  - 長押しで地点追加（sheet）
  - MapKitのデフォルトPOIタップから地点追加（施設名/座標を引き継ぐ）
- 編集
  - 登録地点アノテーションタップ→地点詳細/編集（sheet）
- 右上の`+`ボタンは置かない

## Phase 3: 地点編集（sheet）
- 店名/メモ
- タグ（複数）: 追加/削除（PointTag）
- Entry: 追加/削除/並び替え
- 通知: ON/OFF + 通知メモ（`NotificationConfig.description`）
- 座標の直接編集はしない

## Phase 4: 20件上限の導線
- 通知ONにしようとして上限ならアラートで `キャンセル / 手動 / 自動`
  - 手動: Notifications画面でOFFする地点を選ぶ
  - 自動: `NotificationConfig.lastEnabledAt` が古いものをOFFして枠を空ける

## Phase 5: 設定/タグ編集
- 設定は`Stepper`中心ではなく、数値入力（TextField）を基本にする
- `Tag.defaults` を用意し、設定画面から編集できるようにする
- ユーザー独自タグの作成は課金で解放（課金境界は既にある前提）

## Phase 6: 位置情報・通知（OS制約に寄せる）
- LocationService（actor）
  - 権限の確認/要求（必要最小限。「常に許可」が必須でないなら求めない）
  - ジオフェンス監視の登録/解除（通知ON最大20件）
- enterイベント → 再Enter条件（時間 + 距離）判定 → ローカル通知表示
- 通知タイプ（リピート / スヌーズ / 1回のみ）の反映
- Deep link
  - 通知タップで該当Point詳細へ
