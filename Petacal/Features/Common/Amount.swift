import Foundation
import PetaCore

/// Amounts on the screens, in the currency chosen in 設定 (the device region's at first).
/// Records keep `Int` amounts in that currency's smallest unit; nothing is converted when the
/// currency changes (design/design-spec.md D.2).
enum Amount {
    static let currencyKey = "money.currency"

    static var currency: String {
        UserDefaults.standard.string(forKey: currencyKey) ?? Money.defaultCurrency(for: .current)
    }

    /// Yen on a Japanese device: the old look with 円 behind the number.
    static var isJapaneseYen: Bool {
        currency == "JPY" && Locale.current.language.languageCode?.identifier == "ja"
    }

    /// "+5,400円" / "−$54.20". unit false: the short form in the month cells ("+5,400" / "−$54").
    static func signed(_ value: Int, unit: Bool = true) -> String {
        if !unit && isJapaneseYen { return Yen.signed(value, unit: false) }
        return Money.text(value, currency: currency, locale: .current, signed: true, whole: !unit)
    }

    /// "12,100円" / "$121.00" (the sign is dropped; spending totals).
    static func plain(_ value: Int) -> String {
        Money.text(value, currency: currency, locale: .current)
    }

    /// The mark next to an amount field: 円, $, €.
    static var unitLabel: String {
        if isJapaneseYen { return "円" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = .current
        formatter.currencyCode = currency
        return formatter.currencySymbol ?? currency
    }

    /// SF Symbol for the chosen currency (a plain banknote when there is no mark for it).
    static var symbol: String {
        switch currency {
        case "JPY", "CNY": "yensign.circle"
        case "USD", "CAD", "AUD", "NZD", "SGD", "HKD", "TWD", "MXN": "dollarsign.circle"
        case "EUR": "eurosign.circle"
        case "GBP": "sterlingsign.circle"
        case "KRW": "wonsign.circle"
        case "INR": "indianrupeesign.circle"
        default: "banknote"
        }
    }

    /// True when amounts have decimals (cents): the field then takes a decimal keyboard.
    static var hasDecimals: Bool { Money.minorUnits(currency) > 0 }

    /// What the amount field shows for a stored amount: "2400", "54.20" (no sign, no grouping).
    static func fieldText(_ value: Int) -> String {
        let digits = Money.minorUnits(currency)
        let magnitude = value.magnitude
        guard digits > 0 else { return String(magnitude) }
        var scale: UInt = 1
        for _ in 0..<digits { scale *= 10 }
        let fraction = String(magnitude % scale)
        let separator = Locale.current.decimalSeparator ?? "."
        return "\(magnitude / scale)\(separator)\(String(repeating: "0", count: digits - fraction.count))\(fraction)"
    }

    /// What was typed in an amount field, in the smallest unit (full-width digits count too).
    static func parse(_ text: String) -> Int? {
        Money.parse(JapaneseDateParser.normalize(text).replacingOccurrences(of: "，", with: ",")
            .replacingOccurrences(of: "．", with: "."), currency: currency)
    }

    /// A stored amount in whole units for the charts' axes (5420 cents -> 54.2 dollars, 2400 yen -> 2400).
    static func chartValue(_ value: Int) -> Double {
        var scale = 1.0
        for _ in 0..<Money.minorUnits(currency) { scale *= 10 }
        return Double(value) / scale
    }

    /// The budget is set in whole units (yen, dollars); the totals are in the smallest unit.
    static func fromWhole(_ value: Int) -> Int {
        var out = value
        for _ in 0..<Money.minorUnits(currency) { out *= 10 }
        return out
    }
}
