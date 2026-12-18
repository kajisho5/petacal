import Foundation
import Testing
@testable import PetaCore

/// Gregorian calendar in New York time, weeks starting on Sunday. "Now" is Friday, Dec 18, 2026, 10:00.
private let ny: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    calendar.firstWeekday = 1
    return calendar
}()
private let now: Date = {
    var c = DateComponents()
    c.year = 2026; c.month = 12; c.day = 18; c.hour = 10
    return ny.date(from: c)!
}()
private func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }
private func time(_ h: Int, _ m: Int = 0) -> QuickAddParser.Time { QuickAddParser.Time(hour: h, minute: m) }

@Suite struct EnglishDateParserTests {
    private func first(_ text: String, monthFirst: Bool = true) -> JapaneseDateParser.Moment? {
        JapaneseDateParser.parse(text, now: now, calendar: ny, monthFirst: monthFirst).first
    }

    @Test func readsMonthNames() {
        #expect(first("Dec 20")?.day == day(2026, 12, 20))
        #expect(first("December 20th, 2027")?.day == day(2027, 12, 20))
        #expect(first("Fri, Jan 8")?.day == day(2027, 1, 8))           // January has passed: next year
        #expect(first("the 3rd of March")?.day == day(2027, 3, 3))
        #expect(first("20 Dec 2026")?.day == day(2026, 12, 20))
        #expect(first("Sept. 5")?.day == day(2027, 9, 5))
        #expect(first("Dec 2026") == nil)
    }

    @Test func readsRelativeWordsAndWeekdays() {
        #expect(first("tomorrow")?.day == day(2026, 12, 19))
        #expect(first("Tonight")?.day == day(2026, 12, 18))
        #expect(first("the day after tomorrow")?.day == day(2026, 12, 20))
        #expect(first("Monday")?.day == day(2026, 12, 21))
        #expect(first("friday")?.day == day(2026, 12, 18))              // today counts
        #expect(first("next Fri")?.day == day(2026, 12, 25))
        #expect(first("next sat")?.day == day(2026, 12, 19))
        #expect(first("we sat down") == nil)                            // "sat" alone is a word
        #expect(first("the sun was out") == nil)
    }

    @Test func numericDatesFollowTheRegion() {
        #expect(first("12/20")?.day == day(2026, 12, 20))
        #expect(first("12/20/2026")?.day == day(2026, 12, 20))
        #expect(first("20/12/2026", monthFirst: false)?.day == day(2026, 12, 20))
        #expect(first("1/2", monthFirst: false)?.day == day(2027, 2, 1))
        #expect(first("20/12/26", monthFirst: true) == nil)             // no 20th month
        #expect(first("2026-12-20")?.day == day(2026, 12, 20))
    }

    @Test func readsEnglishTimes() {
        #expect(first("Dec 20 at 3pm")?.hour == 15)
        #expect(first("tomorrow 10:30 a.m.").map { [$0.hour, $0.minute] } == [10, 30])
        #expect(first("Monday 12am")?.hour == 0)
        #expect(first("Monday 12 pm")?.hour == 12)
        #expect(first("Monday noon")?.hour == 12)
        #expect(first("Monday 19:00")?.hour == 19)
        #expect(first("Monday 13pm")?.hour == nil)
    }

    @Test func monthOrderComesFromTheLocale() {
        #expect(EnglishDates.monthFirst(for: Locale(identifier: "en_US")))
        #expect(EnglishDates.monthFirst(for: Locale(identifier: "ja_JP")))
        #expect(!EnglishDates.monthFirst(for: Locale(identifier: "en_GB")))
        #expect(!EnglishDates.monthFirst(for: Locale(identifier: "de_DE")))
    }
}

@Suite struct EnglishQuickAddTests {
    private func parse(_ text: String, monthFirst: Bool = true) -> QuickAddParser.Result {
        QuickAddParser.parse(text, now: now, calendar: ny, monthFirst: monthFirst)
    }

    @Test func splitsTitleDateAndTime() {
        let r = parse("Dentist tomorrow 3pm")
        #expect(r.title == "Dentist")
        #expect(r.day == day(2026, 12, 19))
        #expect(r.start == time(15))
        #expect(r.matched == ["tomorrow", "3pm"])
    }

    @Test func takesConnectorsWithTheWords() {
        let r = parse("Dinner with Alex on Dec 20 at 7:30pm")
        #expect(r.title == "Dinner with Alex")
        #expect(r.day == day(2026, 12, 20))
        #expect(r.start == time(19, 30))
        #expect(r.matched == ["Dec 20", "7:30pm"])
    }

    @Test func readsRanges() {
        #expect(parse("Workshop Fri 3-5pm").start == time(15))
        #expect(parse("Workshop Fri 3-5pm").end == time(17))
        #expect(parse("Brunch Sunday 11-1pm").start == time(11))
        #expect(parse("Brunch Sunday 11-1pm").end == time(13))
        #expect(parse("Call 10am to 11:30am").end == time(11, 30))
        #expect(parse("Late shift 9pm - 11pm").start == time(21))
        #expect(parse("Late shift 9pm - 11pm").end == time(23))
        #expect(parse("Late shift 9pm - 11pm").title == "Late shift")
    }

    @Test func leavesNumbersThatAreNotTimes() {
        let r = parse("Buy 3 apples")
        #expect(r.title == "Buy 3 apples")
        #expect(r.day == nil)
        #expect(r.start == nil)
    }

    @Test func japaneseStillWorks() {
        let r = parse("明日15時〜17時 打ち合わせ")
        #expect(r.title == "打ち合わせ")
        #expect(r.start == time(15))
        #expect(r.end == time(17))
    }
}

@Suite struct EnglishExtractorTests {
    @Test func findsEventsInAMessage() {
        let text = """
        Hi! The rehearsal is on Dec 20 at 2pm. Dinner after that? Also, the team meeting is next Monday 10-11am.
        See you then.
        """
        let events = TextEventExtractor.extract(text, now: now, calendar: ny)
        #expect(events.count == 2)
        #expect(events.first?.title == "The rehearsal")
        #expect(events.first?.day == day(2026, 12, 20))
        #expect(events.first?.start == time(14))
        #expect(events.last?.title == "the team meeting")
        #expect(events.last?.day == day(2026, 12, 21))                  // "next" = the coming one, not today
        #expect(events.last?.start == time(10))
        #expect(events.last?.end == time(11))
    }

    @Test func keepsShortFormsInOneSentence() {
        let events = TextEventExtractor.extract("Checkup with Dr. Lee on Dec. 22 at 9 a.m. Bring the card.", now: now, calendar: ny)
        #expect(events.count == 1)
        #expect(events.first?.title == "Checkup with Dr. Lee")
        #expect(events.first?.start == time(9))
    }

    @Test func emptyEnglishTitleIsEvent() {
        #expect(TextEventExtractor.extract("Tomorrow at 3pm.", now: now, calendar: ny).first?.title == "Event")
        #expect(TextEventExtractor.extract("明日15時", now: now, calendar: ny).first?.title == "予定")
    }
}

@Suite struct EnglishReceiptTests {
    @Test func readsADollarReceipt() {
        let text = """
        CORNER BAKERY (fictional)
        12/16/2026 08:41
        Bagel            $3.50
        Coffee           $2.25
        Subtotal         $5.75
        Tax              $0.51
        TOTAL            $6.26
        """
        let draft = ReceiptReader.read(text, now: now, calendar: ny, currency: "USD")
        #expect(draft.amount == 626)
        #expect(draft.isPlus == false)
        #expect(draft.day == day(2026, 12, 16))
    }

    @Test func readsEurosAndPlainDecimals() {
        let euro = ReceiptReader.read("Summe 54,20 €\n16.12.2026", now: now, calendar: ny, currency: "EUR", monthFirst: false)
        #expect(euro.amount == 5420)
        #expect(euro.day == day(2026, 12, 16))
        #expect(ReceiptReader.read("Amount due 1,234.56", now: now, calendar: ny, currency: "USD").amount == 123456)
        #expect(ReceiptReader.read("Refund +$12", now: now, calendar: ny, currency: "USD").isPlus == true)
        #expect(ReceiptReader.read("Payout received: USD 80.00", now: now, calendar: ny, currency: "USD").amount == 8000)
        #expect(ReceiptReader.read("Payout received: USD 80.00", now: now, calendar: ny, currency: "USD").isPlus == true)
    }

    @Test func yenReceiptsAreUnchanged() {
        let draft = ReceiptReader.read("合計 ¥2,400\n2026/12/16", now: now, calendar: ny)
        #expect(draft.amount == 2400)
        #expect(draft.isPlus == false)
    }
}

@Suite struct EnglishTextTests {
    @Test func readsEnglishAIReplies() {
        let reply = AIReply.parse("Title: Rehearsal\nPlace: Hall B")
        #expect(reply == AIReply(title: "Rehearsal", place: "Hall B"))
        #expect(AIReply.parse("title: Lunch\nlocation: unknown") == AIReply(title: "Lunch", place: nil))
        let record = RecordAIReply.parse("Title: Groceries\nCategory: Food")
        #expect(record.title == "Groceries")
        #expect(record.category == "Food")
        #expect(RecordAIReply.checked(RecordAIReply(title: "Paid $54"), known: []).title == nil)
    }

    @Test func writesTheCandidateMessageInEnglish() {
        let start = ny.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 10))!
        let slot = TimeRange(start: start, end: start.addingTimeInterval(3600))
        let us = Locale(identifier: "en_US")
        #expect(SlotFinder.line(for: slot, calendar: ny, locale: us) == "Tue, Dec 22, 10:00\u{202F}AM – 11:00\u{202F}AM"
            || SlotFinder.line(for: slot, calendar: ny, locale: us) == "Tue, Dec 22, 10:00 AM – 11:00 AM")
        let message = SlotFinder.message(for: [slot], calendar: ny, locale: us)
        #expect(message.hasPrefix("Would any of these times work for you?\n• Tue, Dec 22"))
        #expect(SlotFinder.message(for: [slot], calendar: ny).hasPrefix("以下の日程はいかがでしょうか。\n・12/22（火） 10:00〜11:00"))
    }

    @Test func namesColorsInEnglish() {
        let preset = ColorPalette.presets[35]   // pink, vivid
        #expect(ColorPalette.name(of: preset, locale: Locale(identifier: "en_US")) == "Pink, vivid")
        #expect(ColorPalette.name(of: preset, locale: Locale(identifier: "ja_JP")) == preset.name)
    }
}
