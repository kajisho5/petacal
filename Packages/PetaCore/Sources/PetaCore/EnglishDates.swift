import Foundation

/// English date and time words, shared by `JapaneseDateParser` (which reads both languages) and
/// `QuickAddParser`. Regular expressions here are meant to be used case-insensitively.
public enum EnglishDates {
    /// "Dec", "Dec.", "December", "Sept".
    static let month = #"(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\.?"#
    /// Any weekday spelling, for use next to a date ("Fri, Dec 20") or after "next".
    static let weekdayAny = #"(?:sun(?:day)?|mon(?:day)?|tue(?:s(?:day)?)?|wed(?:nesday)?|thu(?:r(?:s(?:day)?)?)?|fri(?:day)?|sat(?:urday)?)\.?"#
    /// Weekdays that can stand alone without being mistaken for words ("sat", "sun" and "wed" can't).
    static let weekdayAlone = #"(sunday|monday|tuesday|wednesday|thursday|friday|saturday|mon|tues?|thu(?:rs?)?|fri)\.?"#
    static let ordinal = #"(?:st|nd|rd|th)?"#
    /// "3pm", "3 pm", "3:30 p.m.", "noon", "midnight".
    static let time = #"(?<![\d:])\d{1,2}(?::\d{2})?\s*(?:a\.?m\.?|p\.?m\.?)(?![a-z])|\bnoon\b|\bmidnight\b"#
    /// The relative words with their day offsets, longest first.
    static let relative: [(String, Int)] = [
        ("day after tomorrow", 2), ("tomorrow", 1), ("tmrw", 1), ("tmr", 1), ("tonight", 0), ("today", 0),
    ]

    private static let monthNumbers: [(String, Int)] = [
        ("jan", 1), ("feb", 2), ("mar", 3), ("apr", 4), ("may", 5), ("jun", 6),
        ("jul", 7), ("aug", 8), ("sep", 9), ("oct", 10), ("nov", 11), ("dec", 12),
    ]
    private static let weekdayNumbers: [(String, Int)] = [
        ("sun", 1), ("mon", 2), ("tue", 3), ("wed", 4), ("thu", 5), ("fri", 6), ("sat", 7),
    ]

    /// 1…12 for a month word.
    static func monthNumber(_ word: String) -> Int? {
        let w = word.lowercased()
        return monthNumbers.first { w.hasPrefix($0.0) }?.1
    }

    /// 1 (Sunday) … 7 (Saturday), as `Calendar` counts weekdays.
    static func weekdayNumber(_ word: String) -> Int? {
        let w = word.lowercased()
        return weekdayNumbers.first { w.hasPrefix($0.0) }?.1
    }

    /// True when the locale writes 12/20 as month/day (the United States, Japan), false for
    /// day/month (the United Kingdom, most of Europe). Used for "12/20" without a year.
    public static func monthFirst(for locale: Locale) -> Bool {
        let format = DateFormatter.dateFormat(fromTemplate: "Md", options: 0, locale: locale) ?? "M/d"
        guard let m = format.firstIndex(of: "M"), let d = format.firstIndex(of: "d") else { return true }
        return m < d
    }

    /// The first English time of day in the text ("3pm", "10:30 a.m.", "noon"), with its location.
    static func firstTime(in text: String) -> (location: Int, hour: Int, minute: Int)? {
        let ns = NSString(string: text)
        guard let regex = try? NSRegularExpression(
            pattern: #"(?<![\d:])(\d{1,2})(?::(\d{2}))?\s*(a|p)\.?m\.?(?![a-z])|\b(noon|midnight)\b"#,
            options: .caseInsensitive) else { return nil }
        for m in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            if m.range(at: 4).location != NSNotFound {
                let word = ns.substring(with: m.range(at: 4)).lowercased()
                return (m.range.location, word == "noon" ? 12 : 0, 0)
            }
            guard var hour = Int(ns.substring(with: m.range(at: 1))), (1...12).contains(hour) else { continue }
            let minute = m.range(at: 2).location == NSNotFound ? 0 : (Int(ns.substring(with: m.range(at: 2))) ?? 0)
            guard (0...59).contains(minute) else { continue }
            let pm = ns.substring(with: m.range(at: 3)).lowercased() == "p"
            if pm && hour < 12 { hour += 12 }
            if !pm && hour == 12 { hour = 0 }
            return (m.range.location, hour, minute)
        }
        return nil
    }

    /// The next day with this weekday: today counts unless `strictlyAfter` ("next Friday").
    static func upcoming(weekday: Int, from today: DayKey, strictlyAfter: Bool, calendar: Calendar) -> DayKey? {
        guard let start = today.date(calendar: calendar) else { return nil }
        let current = calendar.component(.weekday, from: start)
        var ahead = (weekday - current + 7) % 7
        if ahead == 0 && strictlyAfter { ahead = 7 }
        return calendar.date(byAdding: .day, value: ahead, to: start).map { DayKey(date: $0, calendar: calendar) }
    }
}
