import Foundation
import PetaCore

/// Dates as text. A Japanese device keeps the forms the screens were designed with ("11月18日（水）");
/// any other language gets the locale's own forms ("Wed, Nov 18"), never a hand-built English one.
enum DateText {
    static var isJapanese: Bool { Locale.current.language.languageCode?.identifier == "ja" }

    private static func format(_ template: String, _ date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }

    private static func date(_ year: Int, _ month: Int, _ day: Int = 1, calendar: Calendar) -> Date {
        DayKey(year: year, month: month, day: day).date(calendar: calendar) ?? Date()
    }

    /// "2026年11月" / "November 2026". short: "Nov 2026" (narrow places such as the 集計 month button).
    static func month(year: Int, month: Int, short: Bool = false, calendar: Calendar = .current) -> String {
        if isJapanese { return "\(year)年\(month)月" }
        return format(short ? "yMMM" : "yMMMM", date(year, month, calendar: calendar), calendar: calendar)
    }

    /// "11月" / "Nov" (chart axes).
    static func monthOnly(year: Int, month: Int, calendar: Calendar = .current) -> String {
        if isJapanese { return "\(month)月" }
        return format("MMM", date(year, month, calendar: calendar), calendar: calendar)
    }

    /// "11月18日" / "Nov 18"; with weekday "11月18日（水）" / "Wed, Nov 18"; with year "2026年11月18日（水）".
    static func day(_ key: DayKey, weekday: Bool = false, year: Bool = false, calendar: Calendar = .current) -> String {
        if isJapanese {
            var text = (year ? "\(key.year)年" : "") + "\(key.month)月\(key.day)日"
            if weekday, let w = key.weekday(calendar: calendar) { text += "（\(DayKey.weekdaySymbolsJa[w - 1])）" }
            return text
        }
        let template = (year ? "y" : "") + (weekday ? "EEE" : "") + "MMMd"
        return format(template, date(key.year, key.month, key.day, calendar: calendar), calendar: calendar)
    }

    /// For VoiceOver: "11月18日 水曜日" / "Wednesday, November 18".
    static func spokenDay(_ key: DayKey, calendar: Calendar = .current) -> String {
        if isJapanese {
            var text = "\(key.month)月\(key.day)日"
            if let w = key.weekday(calendar: calendar) { text += " \(DayKey.weekdaySymbolsJa[w - 1])曜日" }
            return text
        }
        return format("EEEEMMMMd", date(key.year, key.month, key.day, calendar: calendar), calendar: calendar)
    }

    /// "18日" / "18" (the day of the month alone, for chart labels).
    static func dayOfMonth(_ day: Int) -> String {
        isJapanese ? "\(day)日" : "\(day)"
    }

    /// A week: "11月15日〜21日" / "Nov 15 – 21"; across months "11月29日〜12月5日" / "Nov 29 – Dec 5".
    static func week(from first: DayKey, to last: DayKey, calendar: Calendar = .current) -> String {
        if isJapanese {
            return first.month == last.month
                ? "\(first.month)月\(first.day)日〜\(last.day)日"
                : "\(first.month)月\(first.day)日〜\(last.month)月\(last.day)日"
        }
        let start = day(first, calendar: calendar)
        let end = first.month == last.month ? "\(last.day)" : day(last, calendar: calendar)
        return "\(start) – \(end)"
    }

    /// "15:00" on a Japanese device, the locale's clock elsewhere ("3:00 PM").
    static func clock(_ date: Date, calendar: Calendar = .current) -> String {
        if isJapanese {
            let c = calendar.dateComponents([.hour, .minute], from: date)
            return String(format: "%d:%02d", c.hour ?? 0, c.minute ?? 0)
        }
        return format("jmm", date, calendar: calendar)
    }

    /// A weekday heading from 1 (Sunday) to 7: "日" / "Sun".
    static func weekday(_ weekday: Int, calendar: Calendar = .current) -> String {
        let index = (weekday - 1 + 7) % 7
        if isJapanese { return DayKey.weekdaySymbolsJa[index] }
        var local = calendar
        local.locale = .current
        return local.shortStandaloneWeekdaySymbols[index]
    }

    /// The same, from a Japanese symbol (MonthGrid gives those): "水" -> "Wed".
    static func weekday(japanese symbol: String, calendar: Calendar = .current) -> String {
        guard !isJapanese, let index = DayKey.weekdaySymbolsJa.firstIndex(of: symbol) else { return symbol }
        return weekday(index + 1, calendar: calendar)
    }

    /// The mark between two times or days: "〜" / " – ".
    static var rangeMark: String { isJapanese ? "〜" : " – " }
}
