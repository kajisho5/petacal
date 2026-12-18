# App Review へのメモ（Mac 版 1.0）

- `tools/asc_release.py` を `PLATFORM=MAC_OS` で動かすと、下の「メモ（英語）」の目印（field:notes）の間を、Mac 版のメモ欄に書き込む。
- Mac 版 1.0 は、審査に通った iPhone／iPad 版 1.0（ビルド 18、コミット e4d3270）と同じコードからビルドする。書いてよいのはそこに入っている機能だけ（Google の直接の連携・英語・iCloud 同期は書かない）。
- 本人は Mac を持っていないので、Mac での画面収録は無い。iPhone 版の審査で送った画面収録と同じ流れだと書く（推測：Apple がもう一度 Mac の収録を求めることはありうる）。

## メモ（英語・Apple に送る文）

<!-- field:notes -->
This is the Mac version of Petacal. It is built from the same code as the iPhone/iPad version 1.0, which App Review approved in December 2026 after we answered the Guideline 2.1 information request (screen recording and the answers below). The features are the same; only the layout follows the Mac.

1. SCREEN RECORDING
The screen recording sent with the iPhone/iPad review shows the same flow: first launch and calendar permission, the month view, adding an event, importing an event from pasted text, adding a record with an amount, the Stats tab, and buying Pro (sandbox). There is no account registration, no login and no user-generated content shared with other people, so those flows do not exist in the app.

On the Mac: the window has a sidebar (Calendar, Records, Stats, Search, and the calendars to show). The + button in the toolbar adds an event or a record. Settings open from Petacal > Settings… (Command-Comma).

2. PURPOSE AND AUDIENCE
Petacal is a personal calendar that keeps the user's events and daily records (amount of money in or out, a category, a note and photos) on the same month view. It is for people who want to see their plans and their spending or income for hobbies and daily life in one place. Records are for the user's own bookkeeping only: the app does not sell, place or recommend bets or trades, and it has no links to betting or trading services.

3. HOW TO USE THE MAIN FEATURES
No login or sample file is needed.
- On first launch, click Continue and allow full access to calendars. The calendars already set up on the Mac (iCloud, Google added in System Settings > Internet Accounts, etc.) are shown. Without permission, the records features still work.
- Calendar: switch Day / Week / Month. The + button: add an event / make an event from pasted text / candidate dates (Pro) / add a record / turn photos into records.
- Make an event from pasted text: paste Japanese text such as "12月20日 15時 図書館で打ち合わせ" (Dec 20, 3 pm, meeting at the library). The app reads the date and time and proposes an event; nothing is saved until the user confirms.
- Records: list of records. Stats: monthly totals and daily changes. Settings: display pattern, colors, calendars to show, record lock (Touch ID or the Mac's password), budget, Pro.
- Pro (in-app purchase, the same products as on iPhone/iPad): yearly 4,800 JPY with a 1-week free trial, monthly 500 JPY with a 1-week free trial, or lifetime 9,800 JPY. Open it from Settings > "Petacal Pro" > "See Pro" (Pro の内容を見る), or from any Pro-only button (for example "make a summary image" in Stats). Restore Purchases is on the same screen.

4. EXTERNAL SERVICES
The app uses no developer server, no third-party SDK, no login service, no analytics and no ads. It uses only Apple frameworks on the device: EventKit (the user's calendars), StoreKit 2 (in-app purchase), LocalAuthentication (record lock), UserNotifications (budget alerts, only when the user turns them on), Vision (reading text in photos, on device), Foundation Models (Apple's on-device language model, to tidy the title and find the place of an imported event; only where Apple Intelligence is available; the date, time and amounts are computed by the app's own code, not by the model).

5. REGIONAL DIFFERENCES
The app is available in Japan only and its interface is in Japanese. It works the same everywhere it is available. The on-device AI step is shown only when Apple Intelligence is available; otherwise the import works without it.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. The app is not a financial, gambling, medical or other regulated service, and it contains no third-party protected material.
<!-- /field -->
