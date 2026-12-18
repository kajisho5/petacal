#!/usr/bin/env python3
"""English mocks (D. English support): the same parts as design/build.py, with every piece of text
translated where it is drawn, so that English lengths show up in the layout (overflow, wrapping).
Fictional data only. The currency in these mocks is US dollars (the device's region decides it in the app).
Any Japanese text without a translation stops the script, so nothing is left untranslated.
Run: python3 design/en_mocks.py  (writes design/mocks/en-*.svg/png and design/overview/en-*.png)
"""
import contextlib
import io
import re
import subprocess
import sys
from pathlib import Path
from xml.sax.saxutils import escape

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
with contextlib.redirect_stdout(io.StringIO()):
    import build as B  # noqa: E402  (importing rewrites the Japanese mocks, unchanged)

FONT_EN = "-apple-system, 'SF Pro Text', 'Noto Sans', 'DejaVu Sans', sans-serif"
JA = re.compile(r"[\u3040-\u30ff\u4e00-\u9fff（）〜「」・、。！]")

WEEKDAY = dict(zip("日月火水木金土", ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]))
SWITCH = {"日": "Day", "週": "Week", "月": "Month"}

EN = {
    # S-01 calendar
    "今日": "Today", "2026年11月": "November 2026", "収支 +6,600円": "Money +$66.00",
    "推し活 12,100円": "Hobbies $121.00", "文化の": "Culture…", "展示会の設営と本番": "Expo setup and show day",
    "出張（みなと市）": "Business trip (Harbor City)", "週次ミ": "Weekly…", "そらま": "Bean S…", "家族で": "Family…",
    "打ち合": "Meetin…", "ソラマメーズ遠征": "Beanstalks tour trip", "資料提": "Send d…", "懇親会": "Team dinner",
    "実家へ帰省": "Visit parents", "大掃除": "Clean-up", "実家へ帰": "Visit pa…",
    "カレンダー": "Calendar", "記録": "Records", "集計": "Stats", "設定": "Settings",
    # S-15 quick add
    "新しい予定": "New Event", "明日15時 打ち合わせ": "tomorrow 3pm meeting",
    "「明日15時」を日時として読み取りました。": "Read \u201ctomorrow 3pm\u201d as the date and time.",
    "題名は「打ち合わせ」になります。": "The title will be \u201cmeeting\u201d.",
    "開始": "Starts", "11月12日（木） 15:00": "Thu, Nov 12  3:00 PM", "終了": "Ends",
    "11月12日（木） 16:00": "Thu, Nov 12  4:00 PM", "終日": "All-day", "仕事": "Work", "色": "Color",
    "カレンダーの色": "Calendar color", "くわしく設定（場所・くり返し・通知）": "More options (location, repeat, alerts)",
    "（システムのキーボード）": "(system keyboard)",
    # S-09 record
    "記録を追加": "Add Record", "収支": "Money", "推し活": "Hobbies", "自由": "Note", "日付": "Date",
    "11月11日（水）": "Wed, Nov 11", "種目": "Category", "金額": "Amount", "円": "USD", "メモ": "Note",
    "午前の取引": "Morning trade", "写真": "Photos", "写真から金額と日付を読み取ります": "Reads the amount and date from a photo",
    "無料版は1件に1枚まで": "Free: 1 photo per record", "（システムの数字キーボード）": "(system number pad)",
    # S-07 paywall
    "ペタカレ Pro": "Petacal Pro", "予定も記録も、制限なしで残せます。": "Keep events and records without limits.",
    "AI取り込みが回数の制限なし": "Unlimited AI imports", "無料版は月5回まで": "Free: 5 a month",
    "集計と予算": "Stats and budget",
    "種目別の収支、推し活の予算と使いすぎのお知らせ": "Totals by category, a hobby budget and overspending alerts",
    "写真を1件に10枚まで・まとめ画像": "Up to 10 photos per record, summary image",
    "無料版は1件に1枚": "Free: 1 photo per record", "候補日メーカー": "Suggest Dates",
    "空き時間から日程調整の文面をつくる": "Writes a message with your free times",
    "年額プラン": "Yearly", "最初の1週間無料・2か月分お得": "First week free, 2 months free a year",
    "¥4,800／年": "$29.99/yr", "月額プラン": "Monthly", "最初の1週間無料": "First week free", "¥500／月": "$2.99/mo",
    "買い切り": "Lifetime", "1回の支払いでずっと使えます（お試しなし）": "Pay once, use forever (no free trial)",
    "価格はすべて税込": "Prices include tax where applicable", "1週間無料で始める": "Start 1-Week Free Trial",
    "無料期間が終わると ¥4,800／年で自動更新されます。": "After the trial, renews at $29.99/yr automatically.",
    "解約は「設定」→ 名前 →「サブスクリプション」からいつでも。": "Cancel anytime in Settings > your name > Subscriptions.",
    "購入を復元": "Restore Purchases", "利用規約 ・ プライバシーポリシー": "Terms of Use · Privacy Policy",
    # S-11 stats
    "収支（FX・競馬・競艇）": "Money (trading, side jobs)", "+6,600円": "+$66.00", "プラス2件・マイナス1件": "2 in · 1 out",
    "+5,400円": "+$54.00", "競馬": "Side job", "+3,200円": "+$32.00", "競艇": "Market stall", "−2,000円": "\u2212$20.00",
    "推し活の予算": "Hobby budget", "12,100円": "$121.00", "／ 15,000円": "/ $150.00",
    "予算の81%を使いました（残り2,900円）": "81% of the budget used ($29.00 left)",
    "まとめ画像をつくる": "Make Summary Image", "記録に入力した金額の合計です。": "Totals of the amounts in your records.",
    # S-03 import
    "2件見つかりました": "Found 2 events", "追加する予定を選び、内容を確かめてください。": "Choose the events to add and check them.",
    "打ち合わせ": "Meeting", "11月18日（水） 15:00〜16:00": "Wed, Nov 18  3:00\u20134:00 PM", "会議室B": "Room B",
    "編集": "Edit", "11月25日（水） 19:00〜21:00": "Wed, Nov 25  7:00\u20139:00 PM", "場所の記載なし": "No location given",
    "プライベート": "Personal", "元の文章": "Original text",
    "来週の打ち合わせ、18日(水)15時からで": "Can we do next week's meeting on",
    "お願いします。場所は会議室Bです。": "Wed the 18th at 3pm? We'll use Room B.",
    "25日の懇親会は19時スタートです！": "The team dinner on the 25th starts at 7pm!",
    "AIが読み取った結果です。日時にまちがいが": "Read by on-device AI. Check the dates and",
    "ないか確かめてから追加してください。": "times before you add them.",
    "処理はこのiPhoneの中だけで行われます。": "Everything stays on this iPhone.",
    # S-10 records
    "すべて": "All", "11月11日（水）・今日": "Wed, Nov 11 \u00b7 Today", "FX（午前の取引）": "Trading (morning)",
    "収支・FX": "Money \u00b7 Trading", "11月8日（日）": "Sun, Nov 8", "競艇（午後）": "Market stall (afternoon)",
    "収支・競艇": "Money \u00b7 Market stall", "11月7日（土）": "Sat, Nov 7", "競馬（第5レース）": "Side job (design)",
    "収支・競馬": "Money \u00b7 Side job", "11月3日（火）": "Tue, Nov 3", "ソラマメーズ 新譜…": "Beanstalks new al…",
    "−3,300円": "\u2212$33.00",
}

missing = []


def translate(s, size):
    if s in SWITCH and size == 15:
        return SWITCH[s]
    if s in WEEKDAY:
        return WEEKDAY[s]
    if s in EN:
        return EN[s]
    if JA.search(s):
        missing.append(s)
    return s


def T(x, y, s, size, fill, weight=400, anchor="start", op=None, bg=None, extra=""):
    o = f' opacity="{op}"' if op is not None else ""
    b = f' data-bg="{bg}"' if bg else ""
    return (f'<text x="{x:g}" y="{y:g}" font-family="{FONT_EN}" font-size="{size}" font-weight="{weight}" '
            f'fill="{fill}" text-anchor="{anchor}"{o}{b}{extra}>{escape(translate(s, size))}</text>')


B.T = T


def usd(n, unit=True):
    """Amounts in the mocks are stored like the app: minor units of the person's currency (cents here).
    In the month grid (unit=False) whole dollars keep the cells short."""
    sign = "+" if n > 0 else "\u2212"
    return sign + (f"${abs(n) / 100:,.2f}" if unit else f"${round(abs(n) / 100):,}")


B.yen = usd
EN.update({"¥9,800": "$59.99", "2026年11月 ": "Nov 2026",
           "Money +$66.00 · Hobbies $121.00": "Money +$66.00 · Hobbies $121.00"})
EN["種目別の収支、推し活の予算と使いすぎのお知らせ"] = "By category, a hobby budget, overspending alerts"
EN["写真を1件に10枚まで・まとめ画像"] = "10 photos per record"
EN["無料版は1件に1枚"] = "Plus a summary image · Free: 1 photo"
EN["写真から金額と日付を読み取ります"] = "Reads the amount and date"
EN["無料版は1件に1枚まで"] = "from a photo · Free: 1 photo"


def cal_header(t, w, title, active):
    """English: the month name is long, so this month's totals go on their own line under it
    (the app uses ViewThatFits: beside the title when it fits, else below)."""
    b = B.iphone_top(t, w, title=title, sub="")
    b.append(B.S(t, 20, 176, "Money +$66.00 \u00b7 Hobbies $121.00", 15))
    b.append(B.seg(t, 16, 190, w - 32, ["日", "週", "月"], active, B.mix(t["sec"], t["bg"], 0.10)))
    return b


def iphone_month_en(theme):
    t = B.THEMES[theme]
    w, h = 402, 874
    b = cal_header(t, w, "2026年11月", 2)
    b.append(B.month_bars(t, 8, 252, (w - 16) / 7, 104, t["bg"]))
    b.append(B.tab_bar(w, h, t))
    return B.svg(w, h, t["bg"], "".join(b))


def iphone_record_en(theme):
    """English: the currency symbol goes before the number ("$54.00"), not after it."""
    svg = B.iphone_record_add(theme)
    return svg.replace(">5,400<", ">$54.00<").replace(">USD<", "><")


def iphone_stats_en(theme):
    """English: the month button says "Nov 2026"; category names get a wider column and the bars
    start after it (names longer than the column are cut with an ellipsis)."""
    svg = B.iphone_stats(theme)
    svg = svg.replace(">November 2026<", ">Nov 2026<")
    for old, new in (('x="100" y="306"', 'x="160" y="306"'), ('x="100" y="354"', 'x="160" y="354"'),
                     ('x="100" y="402"', 'x="160" y="402"')):
        svg = svg.replace(old, new)
    return svg.replace(">Market stall<", ">Market st\u2026<")


def fix_dots(svg, moves):
    for old, new in moves:
        svg = svg.replace(f'<circle cx="{old}"', f'<circle cx="{new}"')
    return svg


SCREENS = [
    ("S-01-month", "Calendar (month)", iphone_month_en),
    ("S-15-quickadd", "New event (quick add)", lambda t: fix_dots(B.iphone_quick_add(t), [(300, 290)])),
    ("S-03-import", "Events from pasted text",
     lambda t: fix_dots(B.iphone_capture(t, "result"), [(326, 318), (274, 300)])),
    ("S-09-record", "Add record", iphone_record_en),
    ("S-10-records", "Records", lambda t: B.iphone_records(t)),
    ("S-11-stats", "Stats", iphone_stats_en),
    ("S-07-paywall", "Petacal Pro", B.iphone_paywall),
]


def png(svg_path, out, width):
    subprocess.run(["rsvg-convert", "-w", str(width), "-o", str(out), str(svg_path)], check=True)


def main():
    made = []
    for key, _, fn in SCREENS:
        for theme in ("light", "dark"):
            svg = fn(theme)
            path = B.OUT / f"en-iphone-{key}-{theme}.svg"
            path.write_text(svg, encoding="utf-8")
            png(path, path.with_suffix(".png"), 804)
            made.append(path)
    if missing:
        sys.exit("untranslated: " + ", ".join(sorted(set(missing))))
    print(f"wrote {len(made)} SVG/PNG pairs")


if __name__ == "__main__":
    main()
