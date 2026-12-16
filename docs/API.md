# API.md

backend（[imano-project/backend](https://github.com/imano-project/backend)）とのやり取りをまとめたものです。
backend は別のリポジトリなので、AI エージェントからは中身が見えません。API を使うコードを書くときは、推測せずにこのファイルを見てください。

> API の形が変わったときは、同じコミットでこのファイルも更新する。backend 側の変更とも合わせる。
> ここに書いていないエンドポイントやフィールドは、使う前に確認する。

最終更新: 2026-12-08

> **現状（2026-12-08）**: 通信するのは、設定画面のテスト用ボタンから mock に行動履歴を送る1本だけ。中身は固定のテスト用データ（`ActivityHistorySampleData`）。本物の backend の受け口はまだ無い（imano-project/backend#2）。天気は backend ではなく、Apple の WeatherKit から端末で直接取っている。

## 基本

- 送り先は `APIConfiguration` が決める
  - `IMANO/IMANO/Secrets.plist`（git に入らない）の `MockAPIBaseURL` があれば、そこ（公開版の mock）に送る
  - 無ければ、ローカルの mock `http://localhost:4010` に送る。`localhost` はシミュレーターからしか届かない（実機からは Mac に届かない）
  - `Secrets.plist` は `IMANO/Secrets.example.plist` をコピーして作る
- 本番の URL: TODO
- 仕様書: mock の OpenAPI（[imano-project/mock](https://github.com/imano-project/mock) の `openapi/`）を正とする
- mock は受け取った本文を保存せず、形もトークンも確かめない。200 が返っても「届いた」ことしか分からない。本文の中身は `POST /app/requests`（受け取った JSON を保存する確認用の窓口）に送って確かめる

## 認証

- 今は `Authorization: Bearer mock-token`（mock は中身を確かめないので固定の文字列）。本番は Cognito と App Attest に変わる予定（TODO: トークンの取り方、期限切れのときの扱い）
- 公開版の mock は Cloudflare Access の後ろにあるので、`CF-Access-Client-Id` と `CF-Access-Client-Secret` のヘッダーも付ける。値は `Secrets.plist` から読み、両方そろっているときだけ付ける
- 秘密情報（API キー、トークン、Cloudflare Access の値）はこのファイルにもコードにも書かない。`Secrets.plist` はアプリに同梱されるので、その設定でビルドしたアプリを人に配らない

## エンドポイント

| メソッド | パス | 用途 | リクエスト | レスポンス |
|---|---|---|---|---|
| POST | `/app/activities/history` | 行動履歴を送る（予定では 0 時から 6 時間ごと。今は設定画面のボタンだけ） | `ActivityHistory`（JSON） | 200、本文なし（mock は `text/plain` を付けることがあるので、2xx なら本文を読まない） |

## モデル

名前は [GLOSSARY.md](GLOSSARY.md) と合わせる。

### ActivityHistory（行動履歴）

| フィールド | 型 | 必須 | 意味 |
|---|---|---|---|
| `historyId` | 文字列 | ○ | 履歴の ID（例: `history_20261120_002`） |
| `userId` | 文字列 | ○ | ユーザーの ID |
| `startAt` / `endAt` | 日時 | ○ | この履歴が対象にする時間の区切り（例: 06:00〜12:00） |
| `activities` | 配列 | ○ | 滞在と移動を時刻順に並べたもの。`type` で見分ける |

滞在（`type: "stay"`）:

| フィールド | 型 | 必須 | 意味 |
|---|---|---|---|
| `label` | 文字列 | | 場所の名前（例: 自宅） |
| `startAt` / `endAt` | 日時 | ○ | いた時間 |
| `latitude` / `longitude` | 数値 | ○ | いた場所 |

移動（`type: "move"`）:

| フィールド | 型 | 必須 | 意味 |
|---|---|---|---|
| `startAt` / `endAt` | 日時 | ○ | 移動していた時間 |
| `from` / `to` | `{ latitude, longitude }` | ○ | 出発地と到着地 |
| `transportMode` | 文字列 | ○ | `walking` / `running` / `cycling` / `automotive` / `unknown` |

- 日時は端末のタイムゾーン付きの ISO 8601（例: `2026-11-20T06:00:00+09:00`）。`JSONEncoder` の `.iso8601` は UTC の `Z` で書くので使わず、`ActivityHistory.makeEncoder()` / `makeDecoder()` を使う
- 形は Notion の「テストデータ取得」の見本に合わせている。backend 側で形が決まったら合わせ直す

## エラー

- 400 / 401 / 500 のとき、本文は `{"error": "BAD_REQUEST" | "UNAUTHORIZED" | "INTERNAL_SERVER_ERROR", "message": "..."}`（`APIErrorResponse`）
- アプリ側は `APIError` に分ける
  - `network`: 通信できない（送り先に届かない、オフライン）
  - `server`: 2xx 以外が返った。ステータスと、読めれば `APIErrorResponse` を持つ。画面には `message` を出す
  - `invalidResponse`: HTTP の応答として読めない
- mock では `Prefer: code=500` ヘッダーを付けるとエラーを返させられる
- 送れなかったときの再送は、まだ作っていない（TODO）

## 書き方のルール

- 1エンドポイント1行。詳しい中身はモデルの節に書く
- backend の仕様書がある場合は、ここに写さずリンクを置き、アプリ側で気をつけることだけを書く
- 更新したら「最終更新」の日付も変える
