# IKITSUKE アプリ概要

## このドキュメントの目的
- 「作るもの/作らないもの」「致命的な設計リスク」「未決事項」を先に固定し、後から読み返しても迷わない状態にする
- 実装に入る前に、技術的負債になりやすい論点（位置情報・通知・データモデル・並行性）をここで潰す

## MVP（最初に出す価値）
- 地図上に地点を登録/編集できる
- 「近づいたら通知」（※通知方式は下の「重要: 位置情報/通知」参照）
- 簡易検索（登録地点の絞り込み + MapKit検索の起点）

## 重要: 位置情報/通知（致命的になりやすい設計論点）
「近づいたら通知」は **ジオフェンス（CLRegion / UNLocationNotificationTrigger）**で実現する。
ジオフェンスには上限（目安: 約20）があるため、通知ON地点を20件に制限し、上限到達時の導線も設計に含める。

### 決めたこと（要件）
- 通知は **到着（enter）のみ**
- 通知タイプは **リピート / スヌーズ / 1回のみ** から選択可能
- 通知の半径は **設定画面の共通設定**で変更可能（デフォルト: **100m**）
  - デフォルト値は **1箇所**で変更できるようにする（定数/設定キーの集中管理）
- 再Enterの定義は「一定時間後（デフォ: 1時間、設定可能）」かつ「一定距離離れた後（デフォ: 1km、設定可能）」の両方を満たすこと
- 登録地点数は上限なし。ただし通知ONにできる地点は **最大20件**
  - 20件はiOSのジオフェンス制約に由来
  - 上限に達した状態でONにしようとしたら、アラートで以下を選べるようにする
    - キャンセル
    - 手動（通知画面でOFFにする地点を選ぶ）
    - 自動（`NotificationConfig.lastEnabledAt` が古いものをOFFして枠を空ける）
- 権限は「必要最小限」。通知機能を有効化する時に必要な権限のみを案内する
  - 「常に許可」が必須でないなら求めない（実機で挙動を検証して確定）

## ユースケース
地図メモアプリ
- お店などをメモできる
- バックグラウンド位置情報で近づいたら通知
- 簡単な経路検索機能

**地図画面(main)**
SwiftUIの`Map`では要件を満たせないため、`UIViewRepresentable`で`MKMapView`をラップして実装する。
- 画面は地図を全面表示（地図+リストの2分割はしない）
- 追加
  - 長押しで地点追加（sheetで地点登録）
  - MapKitのデフォルトPOI（地図上の施設）タップから地点追加（施設名/座標を引き継ぐ）
- 編集
  - 登録地点のアノテーションタップで地点詳細/編集（sheet）
- 遷移ボタン（地図の左上など）
  - 通知画面へ
  - 設定画面へ
- 現在地フォーカスボタン（任意）
- フィルタ/検索（後回し可）
  - テキスト検索（店名/メモ/Entry）
  - タグ検索（PointTagで絞り込み）

**地点詳細/編集画面**
初回は地点登録
2回目以降はEditButtonによる詳細/編集
以下を編集できるように
- 店名
- メモ（Pointのdescription）
- タグ（複数）
  - 追加/削除（PointTagを編集）
- Entry（「普段」何をするか/買うかのテンプレ）
  - 追加/削除/並び替え
- 通知
  - ON/OFF
  - 通知に載せるメモ（`NotificationConfig.description`）
※ 座標の直接編集はしない（ほぼ使われないため）

**通知画面**
- 通知に登録された地点の編集
- 通知ON地点が20件に達した場合の管理（手動OFF / 自動で古いものをOFF）
- 通知のON/OFF設定(iOSの設定にも飛ぶ)
- 位置共有の設定（必要な場合のみ案内）

**設定画面**
以下に遷移可能
- 登録されている地点のリスト
    - さらに地点詳細/編集画面へ遷移
- タグの編集（デフォルトタグの編集 + 課金でユーザー独自タグを解放）
- 使い方
- 通知のON/OFF
- 位置共有の設定（必要な場合のみ案内）
- 通知共通設定
    - 通知半径（デフォルト: 100m）
    - 再Enterの間隔（デフォルト: 1時間）
    - 再Enterに必要な離脱距離（デフォルト: 1km）
  - 値の編集は`Stepper`ではなく数値入力（TextField）を基本にする

**通知**
- 「近づいたら通知」はジオフェンスで実現する（上記「重要: 位置情報/通知」）
- 期待する挙動（例）
  - アプリが起動していなくても通知される
  - 連続通知を避ける（クールダウン、同一地点の再通知条件）
  - 端末再起動後/アップデート後の再開
  - 通知本文は「地点名 + 通知description」を載せる
  - 通知を開いたら「通知内容 + Point詳細」が見える導線にする（例: deep linkで地点詳細を開く）

## 技術スタック

### 地図・位置情報
- MapKit(標準)
    - 店/施設検索機能などをフルに用いること
- CLLocationManager
    - ジオフェンス監視・権限・上限（20件）・再Enter判定の実装に使用

### Entity
- Point(地点)
    - id
    - name
    - description（メモ）
    - coordinate（緯度経度）
    - address（任意）
    - createdAt / updatedAt（任意だが後で効く）
- Entry(やること・買うもの)　※名前悩み中
    - id
    - pointId
    - title（「普段」何をするか/買うか、のテンプレ）
    - sortOrder（任意; 並び替えやすくする）
- Tag(POIタグ)
    - id
    - name
    - color
- PointTag（中間テーブル）
    - pointId
    - tagId
- NotificationConfig（名称案）
    - pointId（Pointからはネストせず、リレーションで引く）
    - isEnabled（通知ON/OFF）
    - description（通知に載せるメモ）
    - alertType（`repeat` / `snooze` / `oneTime`）
    - lastEnabledAt（自動OFF戦略で使用）
    - lastFiredAt（再Enter判定に使用）

### 通知共通設定（AppSettings案）
通知のデフォルト値は「1箇所で変更可能」にする。
- `defaultNotificationRadiusMeters = 100`
- `maxActiveNotifications = 20`
- `reenterIntervalSeconds = 3600`（= 1時間）
- `reenterMinDistanceMeters = 1000`（= 1km）
- `snoozeIntervalSeconds = 600`（= 10分）

### タグ設計（負債ポイント）
タグはアプリ独自のEntityとして扱い、地点には複数タグを付与できる（`PointTag`で多対多）。

デフォルトのタグ一覧は `Tag.defaults` のような **集約プロパティ**に寄せ、後から編集できるようにする。
MapKit POI → Tag のマッピングは当面スキップする（必要になった時に `Tag.defaults` の編集で吸収できる構造にする）。

ユーザーによる独自タグ登録は将来の課金機能として用意する（課金の境界は先に作る）。

### 永続化
- SQLiteData (point-free)
    - Entity系
- UserDefaults 
    - 設定系
### DI
- swift-dependencies
    - SQLiteDataに付属

### アーキテクチャ
- UI層 (MainActor)
    - View
- BE層 (Actor-Isolated)
    - PointsDataStore / TagsDataStore / NotificationConfigsDataStore など
    - LocationService
    - その他必要に応じて
    - 内部に状態を持つ場合はactor 持たない場合はSendableなstruct

View -> DataStore / LocationService（依存注入）
SQLiteDataの購読（`@FetchAll`等）でUIを更新する

#### 重要: 負債になりやすい点（設計メモ）
- **Source of Truthを1つにする**：DBの状態とPresenterの状態が二重管理にならないようにする
- **観測の仕組みを明文化する**：DB更新→UI更新の経路（通知/ストリーム/購読）を固定する
- **LocationServiceは副作用の境界**：権限、監視対象の更新、通知発火抑制を1箇所に集約する
- **課金は境界を先に作る**：`PurchaseManager`（or `PurchasesClient`）を用意して依存注入し、当面はMockで「無課金でも全部通る」にする

### UI
- HIGに則りシンプルで洗練されたUIを用いること
- iOS標準のLiquid Glass（対応OSでは標準に寄せる）
