import Foundation

/// Reads a one-line entry such as "明日15時 打ち合わせ" or "Dentist tomorrow 3pm": pulls out the date
/// and time words and leaves the rest as the title. Plain pattern matching, no AI.
public enum QuickAddParser {
    public struct Time: Equatable, Sendable {
        public var hour: Int
        public var minute: Int
        public init(hour: Int, minute: Int) {
            self.hour = hour
            self.minute = minute
        }
        /// Minutes from midnight.
        public var minutes: Int { hour * 60 + minute }
    }

    public struct Result: Equatable, Sendable {
        /// The entry without the date and time words.
        public var title: String
        public var day: DayKey?
        public var start: Time?
        /// Only when the entry had a range such as "15時〜17時".
        public var end: Time?
        /// The words that were read as date and time, in order (shown back to the person).
        public var matched: [String]
    }

    private static let weekdayTail = #"(?:\s*[(（][月火水木金土日][)）])?"#
    private static let datePatterns = [
        #"\d{4}年\s*\d{1,2}月\s*\d{1,2}日"#,
        #"\d{1,2}月\s*\d{1,2}日"#,
        #"(?<![\d/.])\d{1,2}/\d{1,2}(?![\d/])"#,
        #"(?<![\d月])\d{1,2}日(?!間)"#,
        "明後日|あさって|明日|あした|今日|本日",
        // English (the regular expressions run case-insensitively); "on" in front is taken with the date
        #"(?<![\d/.])\d{1,2}/\d{1,2}/(?:\d{4}|\d{2})(?![\d/])"#,
        englishDate(#"\b(?:\#(EnglishDates.weekdayAny),?\s+)?\#(EnglishDates.month)\s+\d{1,2}\#(EnglishDates.ordinal)\b(?:,?\s+\d{4}\b)?"#),
        englishDate(#"\b(?:\#(EnglishDates.weekdayAny),?\s+)?(?:the\s+)?\d{1,2}\#(EnglishDates.ordinal)\s+(?:of\s+)?\#(EnglishDates.month)(?![a-z])(?:,?\s+\d{4}\b)?"#),
        englishDate(#"\b(?:day\s+after\s+tomorrow|tomorrow|tmrw|tmr|tonight|today)\b"#),
        englishDate(#"\b(?:(?:next|this)\s+\#(EnglishDates.weekdayAny)|\#(EnglishDates.weekdayAlone))(?![a-z])"#),
    ]
    private static func englishDate(_ pattern: String) -> String {
        #"(?:\b(?:on|for)\s+)?(?:"# + pattern + ")"
    }
    private static let timePattern = #"(?:\b(?:at|from)\s+|@\s*)?(?:"# + EnglishDates.time + "|"
        + #"(?:(?:午前|午後|朝|夜)\s*)?\d{1,2}時(?!間)(?:\d{1,2}分|半)?|(?<!\d)\d{1,2}:\d{2}(?!\d)"# + ")"
    /// "3" in "3-5pm" or "11 to 1pm": an hour that takes its am/pm from the time after it.
    private static let bareHour = #"(?:\b(?:at|from)\s+|@\s*)?(?<![\d:])\d{1,2}(?::\d{2})?(?=\s*(?:-|–|—|to|until|till)\s*\d{1,2}(?::\d{2})?\s*[ap]\.?m)"#
    private static let rangeMark = #"\s*(?:[〜~ー－\-–—]|\bto\b|\buntil\b|\btill\b)\s*"#

    /// - monthFirst: how to read "12/20" (see `JapaneseDateParser.parse`).
    public static func parse(_ rawText: String, now: Date, calendar: Calendar, monthFirst: Bool = true) -> Result {
        var text = JapaneseDateParser.normalize(rawText)
        var matched: [String] = []
        var day: DayKey?
        var start: Time?
        var end: Time?

        // The earliest date expression.
        var best: NSRange?
        for pattern in datePatterns {
            guard let regex = try? NSRegularExpression(pattern: "(?:" + pattern + ")" + weekdayTail + "(?:の|に|は)?",
                                                       options: .caseInsensitive) else { continue }
            let all = NSRange(location: 0, length: (text as NSString).length)
            if let match = regex.firstMatch(in: text, range: all),
               best == nil || match.range.location < best!.location {
                best = match.range
            }
        }
        if let range = best {
            let words = (text as NSString).substring(with: range)
            if let found = JapaneseDateParser.parse(words, now: now, calendar: calendar, monthFirst: monthFirst).first?.day {
                day = found
                matched.append(trimParticle(words))
                text = (text as NSString).replacingCharacters(in: range, with: " ")
            }
        }

        // The first time, and an end time when it follows a range mark.
        if let regex = try? NSRegularExpression(
            pattern: "(\(timePattern)|\(bareHour))(?:\(rangeMark)(\(timePattern)))?(?:から|より|に|の|は)?",
            options: .caseInsensitive) {
            let ns = text as NSString
            if let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
               let first = firstTime(ns.substring(with: match.range(at: 1)),
                                     endWords: match.range(at: 2).location == NSNotFound ? nil : ns.substring(with: match.range(at: 2))) {
                start = Time(hour: first.hour, minute: first.minute)
                var words = ns.substring(with: match.range(at: 1))
                if match.range(at: 2).location != NSNotFound,
                   let second = JapaneseDateParser.firstTime(in: ns.substring(with: match.range(at: 2))) {
                    var candidate = Time(hour: second.hour, minute: second.minute)
                    // "3時〜5時" after "午後": carry the afternoon over when the end would be before the start.
                    // (An English end has am/pm, so it is taken as written.)
                    if candidate.minutes <= start!.minutes && candidate.hour < 12
                        && EnglishDates.firstTime(in: ns.substring(with: match.range(at: 2))) == nil { candidate.hour += 12 }
                    if candidate.minutes > start!.minutes && candidate.hour <= 24 {
                        end = candidate
                        words = ns.substring(with: NSRange(location: match.range(at: 1).location,
                                                           length: NSMaxRange(match.range(at: 2)) - match.range(at: 1).location))
                    }
                }
                matched.append(trimConnector(words))
                text = ns.replacingCharacters(in: match.range, with: " ")
            }
        }

        let title = text
            .split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\t" })
            .joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: "、,。 "))
        return Result(title: title, day: day, start: start, end: end, matched: matched)
    }

    /// The start time. A bare hour ("3" in "3-5pm") takes the end's am/pm, or am when that would put
    /// the start after the end ("11-1pm" is 11am to 1pm).
    private static func firstTime(_ words: String, endWords: String?) -> (hour: Int, minute: Int)? {
        if let time = JapaneseDateParser.firstTime(in: words) { return time }
        guard let endWords, let end = EnglishDates.firstTime(in: endWords) else { return nil }
        let meridiem = end.hour >= 12 ? "pm" : "am"
        let digits = words.filter { $0.isNumber || $0 == ":" }
        guard let start = EnglishDates.firstTime(in: digits + meridiem) else { return nil }
        if start.hour * 60 + start.minute >= end.hour * 60 + end.minute, meridiem == "pm" {
            return EnglishDates.firstTime(in: digits + "am").map { ($0.hour, $0.minute) }
        }
        return (start.hour, start.minute)
    }

    /// "at 3pm" -> "3pm", "on Dec 20" -> "Dec 20" (shown back to the person).
    private static func trimConnector(_ words: String) -> String {
        var out = words.trimmingCharacters(in: .whitespaces)
        for word in ["at ", "from ", "on ", "for ", "@"] where out.lowercased().hasPrefix(word) && out.count > word.count {
            out = String(out.dropFirst(word.count)).trimmingCharacters(in: .whitespaces)
            break
        }
        return out
    }

    private static func trimParticle(_ words: String) -> String {
        var out = trimConnector(words)
        for particle in ["の", "に", "は"] where out.hasSuffix(particle) && out.count > 1 {
            out.removeLast()
            break
        }
        return out
    }
}
