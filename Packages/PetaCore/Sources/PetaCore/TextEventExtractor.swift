import Foundation

/// An event found in pasted text. The person checks and edits it before anything is saved.
public struct ExtractedEvent: Equatable, Sendable {
    public var title: String
    public var day: DayKey
    /// nil means an all-day event.
    public var start: QuickAddParser.Time?
    public var end: QuickAddParser.Time?

    public init(title: String, day: DayKey, start: QuickAddParser.Time? = nil, end: QuickAddParser.Time? = nil) {
        self.title = title
        self.day = day
        self.start = start
        self.end = end
    }
}

/// Finds events in a pasted message: one per sentence that has a date. Plain pattern matching, no AI,
/// so titles are rough and meant to be corrected on the confirmation screen.
public enum TextEventExtractor {
    public static let untitled = "予定"
    public static let untitledEnglish = "Event"
    private static let breaks: Set<Character> = ["\n", "。", "！", "!", "？", "?"]
    private static let tails = [
        "からでお願いします", "でお願いします", "をお願いします", "お願いします", "スタートです", "開始です",
        "になります", "となります", "の予定です", "予定です", "です", "ます", "スタート", "開始", "から", "より",
    ]
    private static let englishTails = [
        "please", "starting", "starts", "start", "begins", "is", "will be", "at", "on", "from", "for", "by",
    ]
    private static let englishHeads = ["on", "at", "from", "and", "also", "then"]
    private static let edge = CharacterSet(charactersIn: " 、,：:・-—「」（）()　.;")
    /// ". " ends an English sentence, except after a short form ("Dec. 20", "Dr. Lee"). After "a.m." and
    /// "p.m." it ends one only when a capital letter follows ("9 a.m. Bring", but "9 a.m. tomorrow").
    private static let englishStop = try? NSRegularExpression(
        pattern: #"(?<!\b(?:jan|feb|mar|apr|jun|jul|aug|sep|sept|oct|nov|dec|mon|tue|tues|wed|thu|thur|thurs|fri|sat|sun|st|dr|mr|ms|mrs|[ap]\.m))\.(?=\s|$)|(?<=\b[ap]\.m)\.(?=\s+(?-i:[A-Z])|$)"#,
        options: .caseInsensitive)

    public static func extract(_ rawText: String, now: Date, calendar: Calendar, monthFirst: Bool = true) -> [ExtractedEvent] {
        extractDetailed(rawText, now: now, calendar: calendar, monthFirst: monthFirst).map(\.event)
    }

    /// The same events, each with the sentence it was found in (the AI step reads that sentence again).
    public static func extractDetailed(_ rawText: String, now: Date, calendar: Calendar, monthFirst: Bool = true)
        -> [(event: ExtractedEvent, sentence: String)] {
        var text = JapaneseDateParser.normalize(rawText)
        if let englishStop {
            text = englishStop.stringByReplacingMatches(in: text, range: NSRange(location: 0, length: (text as NSString).length),
                                                        withTemplate: "\n")
        }
        var events: [(event: ExtractedEvent, sentence: String)] = []
        for sentence in text.split(whereSeparator: { breaks.contains($0) }) {
            let parsed = QuickAddParser.parse(String(sentence), now: now, calendar: calendar, monthFirst: monthFirst)
            guard let day = parsed.day else { continue }
            let japanese = sentence.unicodeScalars.contains { (0x3040...0x9FFF).contains($0.value) }
            events.append((ExtractedEvent(title: clean(parsed.title, english: !japanese), day: day, start: parsed.start, end: parsed.end),
                           String(sentence).trimmingCharacters(in: .whitespaces)))
        }
        return events
    }

    /// Drops polite endings, leftover particles and punctuation, and keeps the title short.
    /// - english: the sentence has no Japanese, so an empty title becomes "Event".
    static func clean(_ raw: String, english: Bool = false) -> String {
        var title = raw.trimmingCharacters(in: edge)
        var changed = true
        while changed {
            changed = false
            for tail in tails where title.hasSuffix(tail) {
                title = String(title.dropLast(tail.count)).trimmingCharacters(in: edge)
                changed = true
            }
            for particle in ["は", "に", "の", "を", "で", "が"] where title.hasSuffix(particle) {
                title = String(title.dropLast()).trimmingCharacters(in: edge)
                changed = true
            }
            let lower = title.lowercased()
            for tail in englishTails where lower == tail || lower.hasSuffix(" " + tail) {
                title = String(title.dropLast(tail.count)).trimmingCharacters(in: edge)
                changed = true
                break
            }
            for head in englishHeads where title.lowercased().hasPrefix(head + " ") || title.lowercased().hasPrefix(head + ",") {
                title = String(title.dropFirst(head.count)).trimmingCharacters(in: edge)
                changed = true
                break
            }
        }
        title = title.split(separator: " ").joined(separator: " ")
        if title.isEmpty { return english ? untitledEnglish : untitled }
        return title.count > 40 ? String(title.prefix(40)) : title
    }
}
