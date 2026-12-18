import Foundation
import Testing
@testable import PetaCore

@Suite struct MoneyTests {
    let us = Locale(identifier: "en_US")
    let de = Locale(identifier: "de_DE")
    let ja = Locale(identifier: "ja_JP")

    @Test func minorUnitsFollowISO4217() {
        #expect(Money.minorUnits("JPY") == 0)
        #expect(Money.minorUnits("usd") == 2)
        #expect(Money.minorUnits("EUR") == 2)
        #expect(Money.minorUnits("KRW") == 0)
        #expect(Money.minorUnits("KWD") == 3)
    }

    @Test func yenOnAJapaneseDeviceKeepsTheOldLook() {
        #expect(Money.text(5400, currency: "JPY", locale: ja, signed: true) == "+5,400円")
        #expect(Money.text(-2000, currency: "JPY", locale: ja, signed: true) == "\u{2212}2,000円")
        #expect(Money.text(-12100, currency: "JPY", locale: ja) == "12,100円")
        #expect(Money.text(0, currency: "JPY", locale: ja, signed: true) == "0円")
    }

    @Test func otherCurrenciesFollowTheLocale() {
        #expect(Money.text(5420, currency: "USD", locale: us) == "$54.20")
        #expect(Money.text(-5420, currency: "USD", locale: us, signed: true) == "\u{2212}$54.20")
        #expect(Money.text(123456, currency: "USD", locale: us, signed: true) == "+$1,234.56")
        #expect(Money.text(5400, currency: "JPY", locale: us) == "¥5,400")
        #expect(Money.text(5420, currency: "EUR", locale: de).hasPrefix("54,20"))
        #expect(Money.text(5420, currency: "EUR", locale: de).hasSuffix("€"))
        #expect(Money.text(1500, currency: "KWD", locale: us).contains("1.500"))
    }

    @Test func wholeRoundsToUnits() {
        #expect(Money.text(-3300, currency: "USD", locale: us, signed: true, whole: true) == "\u{2212}$33")
        #expect(Money.text(3350, currency: "USD", locale: us, whole: true) == "$34")
        #expect(Money.text(3349, currency: "USD", locale: us, whole: true) == "$33")
        #expect(Money.text(-3300, currency: "JPY", locale: ja, signed: true, whole: true) == "\u{2212}3,300円")
    }

    @Test func parsesWhatPeopleType() {
        #expect(Money.parse("54.2", currency: "USD") == 5420)
        #expect(Money.parse("54", currency: "USD") == 5400)
        #expect(Money.parse("1,234.56", currency: "USD") == 123456)
        #expect(Money.parse("1.234,56", currency: "EUR") == 123456)
        #expect(Money.parse("54,20", currency: "EUR") == 5420)
        #expect(Money.parse(".5", currency: "USD") == 50)
        #expect(Money.parse("1,234", currency: "JPY") == 1234)
        #expect(Money.parse("2400", currency: "JPY") == 2400)
        #expect(Money.parse("1.500", currency: "KWD") == 1500)
    }

    @Test func refusesWhatItCannotRead() {
        #expect(Money.parse("", currency: "USD") == nil)
        #expect(Money.parse("abc", currency: "USD") == nil)
        #expect(Money.parse("12,34,5", currency: "USD") == nil)
        #expect(Money.parse("1.234", currency: "USD") == 123400)   // groups of three: a thousands mark
        #expect(Money.parse("54.205", currency: "USD") == 5420500)  // read as groups, not three decimals
        #expect(Money.parse("1.5", currency: "JPY") == nil)        // yen has no decimals
        #expect(Money.parse("-5", currency: "USD") == nil)
    }

    @Test func defaultCurrencyComesFromTheRegion() {
        #expect(Money.defaultCurrency(for: us) == "USD")
        #expect(Money.defaultCurrency(for: ja) == "JPY")
        #expect(Money.defaultCurrency(for: Locale(identifier: "en_GB")) == "GBP")
    }
}
