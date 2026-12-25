# Google の確認（OAuth の機密性の高いスコープ）の申請

2026-12-22 に公開ステータスを「本番環境」にした。確認が済むまでは「未確認のアプリ」の警告が出ることがあり、新しくつなげる人は合計100人まで（リセット不可）。

## 済んだこと・残り
- 済み：ブランディングの入力、ドメイン `seventh-well.com` の Search Console での確認、ホームページの公開
- 残り：ブランディングの URL を新しいサイトに変える（下の表）、動画の収録、申請

| ブランディングの項目 | 入れるもの |
|---|---|
| ホームページ | https://petacal.seventh-well.com/ |
| プライバシーポリシー | https://petacal.seventh-well.com/privacy/ |

前に入れた `https://seventh-well.com/petacal/` は新しいサイトへ転送される。Google は転送されない URL を求めている。

- 未確認：Search Console のドメインの所有者が、Google Cloud のプロジェクトのオーナーか編集者と同じアカウントか（同じであることが条件）。ロゴが必須かどうか

## スコープの説明（英語。申請の画面に貼る）

### https://www.googleapis.com/auth/calendar.events

Petacal is a calendar app for iPhone, iPad and Mac. When a user connects a Google account, Petacal reads events from the calendars the user selects and shows them in day, week and month views next to the user's own records. When the user adds, edits or deletes an event in Petacal, the app saves that change to Google Calendar. Petacal writes only changes the user makes.

A narrower scope is not sufficient. calendar.events.readonly would not allow users to add, edit or delete events. calendar.events.owned would not cover events on calendars shared with the user, such as a family calendar. We do not request the broader calendar scope because Petacal does not change calendar settings or sharing.

### https://www.googleapis.com/auth/calendar.calendarlist.readonly

Petacal reads the user's list of calendars (names, colors and access level) so that the user can choose which calendars to show, see events in matching colors, and choose where to save a new event. Access is read-only. Petacal does not add, remove or change calendars in the list. The calendar.events scope does not provide this list.

### Data handling

Petacal has no server that receives Google user data. Data moves directly between the user's device and Google over HTTPS. Tokens are stored in the device keychain, and loaded events are stored on the device. Data is not shared with third parties and is not used for advertising or AI training. Disconnect in Settings revokes access and deletes the tokens and events from the device.

## 動画の台本（英語の画面。2分ほど。YouTube に「限定公開」で上げる）

撮る前：1.2 を TestFlight で入れ、端末の言語を英語にする。架空の予定だけを入れたテスト用の Google アカウントを使う（実在の予定・名前・メールを映さない）。通知はオフにする。

| | 画面 | 字幕か声（英語） |
|---|---|---|
| 1 | Petacal を開き、月の画面を見せる | Petacal is a calendar app for iPhone, iPad and Mac. |
| 2 | Settings → Calendar Accounts → Add Google Account → Continue | The user chooses to connect a Google account. |
| 3 | Google のログイン。左下の言語を **English** にする。アドレスバーが見えれば押して `client_id` を見せる | This is the Google consent screen in English. |
| 4 | 同意画面でアプリ名と2つの許可をゆっくり見せ、両方にチェックして進む | Petacal requests access to events and read-only access to the calendar list. |
| 5 | カレンダーの一覧を見せ、1つをオフにしてオンに戻す | The calendar list lets the user choose which calendars to show. |
| 6 | 月の画面で Google の予定を見せ、1件開く | Petacal shows events from Google Calendar. |
| 7 | 予定を追加し、ブラウザの Google カレンダーで同じ予定を見せる | A new event is saved to Google Calendar. |
| 8 | その予定を変更し、次に削除する。ブラウザでも確かめる | The user can also edit and delete events. |
| 9 | Settings → Calendar Accounts → アカウント → Disconnect | Disconnecting revokes access and removes the data from the device. |

「未確認のアプリ」の警告が出たら、そのまま映して進む。iPhone アプリの動画でクライアント ID をどう見せるかは、資料に書かれていない。

## 出典（2026-12-22 に確認）
- 申請の要件：https://developers.google.com/identity/protocols/oauth2/production-readiness/sensitive-scope-verification （最大10日ほど）
- 動画：https://support.google.com/cloud/answer/13804565?hl=en
- ホームページ：https://support.google.com/cloud/answer/13807376
