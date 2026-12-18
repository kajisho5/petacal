# 審査メモ（App Review Information の「メモ」）

2026-11-15 に、バージョン 1.0（ビルド 18）が Guideline 2.1 - Information Needed で戻された。
Apple が求めた6点（画面収録・目的・使い方・外部サービス・地域差・規制）を、下の英文で答える。

- `tools/asc_release.py` が下の「メモ（英語）」の目印（field:notes）の間を読み、App Store Connect のメモ欄に書き込む。
- 本文の VIDEO_URL の目印は、ワークフローの入力 `video_url` に入れた画面収録のリンクに置き換わる（リンクはリポジトリに残さない）。
- 書いてよいのは、バージョン 1.0（ビルド 18）に入っている機能だけ。Google アカウントの直接の連携・iCloud 同期は 1.0 に無いので書かない。

## メモ（英語・Apple に送る文）

<!-- field:notes -->
1. SCREEN RECORDING (iPhone, latest iOS, build 1.0 (18), starts from launch)
{VIDEO_URL}
It shows: first launch and calendar permission, the month view, adding an event, importing an event from pasted text, adding a record with an amount and a photo, the records list, and buying Pro (sandbox) and opening the Pro-only statistics.
There is no account registration, no login and no user-generated content shared with other people, so those flows do not exist in the app.

2. PURPOSE AND AUDIENCE
Petacal is a personal calendar that keeps the user's events and daily records (amount of money in or out, a category, a note and photos) on the same month view. It is for people who want to see their plans and their spending or income for hobbies and daily life in one place. Records are for the user's own bookkeeping only: the app does not sell, place or recommend bets or trades, and it has no links to betting or trading services.

3. HOW TO USE THE MAIN FEATURES
No login or sample file is needed.
- On first launch, tap Continue and allow full access to calendars. The calendars already set up on the device (iCloud, Google added in the Settings app, etc.) are shown. Without permission, the records features still work.
- Calendar tab: switch Day / Week / Month. The + button opens: add an event / make an event from pasted text / candidate dates (Pro) / add a record / turn photos into records. Long-press a day to add an event quickly.
- Make an event from pasted text: paste Japanese text such as "12月20日 15時 図書館で打ち合わせ" (Dec 20, 3 pm, meeting at the library). The app reads the date and time and proposes an event; nothing is saved until the user confirms.
- Records tab: list of records. Stats tab: monthly totals and daily changes. Settings tab: display pattern, colors, calendars to show, record lock (Face ID / passcode), budget, Pro.
- Pro (in-app purchase): yearly 4,800 JPY with a 1-week free trial, monthly 500 JPY with a 1-week free trial, or lifetime 9,800 JPY. Open it from Settings > "Petacal Pro" > "See Pro" (Pro の内容を見る), or from any Pro-only button (for example "make a summary image" in the Stats tab). Pro unlocks per-category statistics, the budget, the monthly summary image, the "candidate dates" message, amount/photo month patterns, up to 10 photos per record and unlimited imports (free: 5 imports a month). Restore Purchases is on the same screen.

4. EXTERNAL SERVICES
The app uses no developer server, no third-party SDK, no login service, no analytics and no ads. It uses only Apple frameworks on the device:
- EventKit (the user's calendars), StoreKit 2 (in-app purchase), LocalAuthentication (record lock), UserNotifications (budget alerts, only when the user turns them on), Vision (reading text in photos, on device), Foundation Models (Apple's on-device language model, to tidy the title and find the place of an imported event; only on devices that support Apple Intelligence; the date, time and amounts are computed by the app's own code, not by the model).

5. REGIONAL DIFFERENCES
The app is available in Japan only and its interface is in Japanese. It works the same everywhere it is available. The on-device AI step is shown only when Apple Intelligence is available on the device; otherwise the import works without it.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. The app is not a financial, gambling, medical or other regulated service, and it contains no third-party protected material.
<!-- /field -->

## メモの日本語訳（確認用。Apple には送らない）

1. 画面収録（iPhone・最新の iOS・ビルド 1.0（18）・起動から）：リンク。初回起動とカレンダーの許可、月の画面、予定の追加、貼り付けた文章から予定の取り込み、金額と写真つきの記録の追加、記録の一覧、Pro の購入（テスト用の購入）と Pro 専用の集計を開くところ。アカウント登録・ログイン・ほかの人と共有する投稿は無い。
2. 目的と利用者：予定と毎日の記録（お金の出入り・種類・メモ・写真）を同じ月の画面に並べる、個人用のカレンダー。記録は自分の帳簿のためだけで、賭けや取引の購入・仲介・おすすめはせず、そうしたサービスへのリンクも無い。
3. 使い方：ログインもサンプルのファイルも不要。初回は「続ける」でカレンダーのフルアクセスを許可。＋ のメニュー、長押しでの追加、貼り付けた文章から予定をつくる（日本語の例文つき。保存は確認のあと）、記録・集計・設定のタブ。Pro は設定の「ペタカレ Pro」か、Pro の機能のボタン（集計の「まとめ画像をつくる」など）から開く。Pro の価格と、Pro で使える機能（無料は取り込みが月5回）。
4. 外部サービス：開発者のサーバー・外部の SDK・ログイン・分析・広告は無し。使うのは端末の中の Apple の仕組みだけ（EventKit、StoreKit 2、LocalAuthentication、UserNotifications、Vision、Foundation Models）。日付・時刻・金額は AI ではなくアプリの計算。
5. 地域差：配信は日本だけ、画面は日本語。AI の段階は Apple Intelligence が使える端末でだけ動き、使えなくても取り込みは動く。
6. 規制のある業種・第三者の権利物：該当しない。
