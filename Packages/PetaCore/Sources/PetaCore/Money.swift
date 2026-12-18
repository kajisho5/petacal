import Foundation

/// Amounts in any currency. An amount is an `Int` in the currency's smallest unit
/// (1 yen, 1 cent), the same `Int` the records already keep, so yen records read unchanged.
/// Nothing is converted between currencies.
public enum Money {
    /// ISO 4217 minor units that are not 2. Foundation on Linux reports 2 for every currency,
    /// so the table is kept here (source: ISO 4217 list one, as published by SIX).
    private static let zeroDigits: Set<String> = [
        "BIF", "CLP", "DJF", "GNF", "ISK", "JPY", "KMF", "KRW", "PYG", "RWF", "UGX", "UYI",
        "VND", "VUV", "XAF", "XOF", "XPF",
    ]
    private static let threeDigits: Set<String> = ["BHD", "IQD", "JOD", "KWD", "LYD", "OMR", "TND"]

    /// Digits after the decimal point: JPY 0, USD 2, KWD 3.
    public static func minorUnits(_ currency: String) -> Int {
        let code = currency.uppercased()
        if zeroDigits.contains(code) { return 0 }
        if threeDigits.contains(code) { return 3 }
        return 2
    }

    /// The currency a new user starts with: the device region's, yen when the region has none.
    public static func defaultCurrency(for locale: Locale) -> String {
        locale.currency?.identifier ?? "JPY"
    }

    /// Text for an amount.
    /// - signed: "+" or "−" (U+2212) in front, so that colour is never the only cue (0 has none).
    ///   Unsigned drops the sign (spending totals).
    /// - whole: rounded to whole units with no decimals (the small amounts in the month cells).
    /// Yen on a Japanese device keeps the old look ("+5,400円"); everything else follows the
    /// locale's currency format ("$54.20", "54,20 €").
    public static func text(_ amount: Int, currency: String, locale: Locale,
                            signed: Bool = false, whole: Bool = false) -> String {
        let code = currency.uppercased()
        let sign = !signed ? "" : (amount > 0 ? "+" : (amount < 0 ? "\u{2212}" : ""))
        if code == "JPY" && locale.language.languageCode?.identifier == "ja" {
            return sign + Yen.grouped(amount) + "円"
        }
        let digits = minorUnits(code)
        let shown = whole ? 0 : digits
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = locale
        formatter.currencyCode = code
        formatter.minimumFractionDigits = shown
        formatter.maximumFractionDigits = shown
        formatter.roundingMode = .halfUp
        let value = Decimal(amount.magnitude) / pow(Decimal(10), digits)
        let body = formatter.string(from: value as NSDecimalNumber) ?? Yen.grouped(amount)
        return sign + body
    }

    /// What a person typed ("54.2", "1,234.56", "1.234,56", "54") as smallest units, or nil.
    /// The last "." or "," followed by 1…digits digits is the decimal point; the rest are
    /// group separators. Extra decimals are not rounded: the input is refused instead.
    public static func parse(_ text: String, currency: String) -> Int? {
        let digits = minorUnits(currency)
        let cleaned = text.filter { !$0.isWhitespace && $0 != "'" }
        guard !cleaned.isEmpty, cleaned.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == "." || $0 == ",") }) else {
            return nil
        }
        var whole = cleaned
        var fraction = ""
        if digits > 0, let mark = cleaned.lastIndex(where: { $0 == "." || $0 == "," }) {
            let after = cleaned[cleaned.index(after: mark)...]
            if (1...digits).contains(after.count) {
                whole = String(cleaned[..<mark])
                fraction = String(after)
            }
        }
        let wholeDigits = whole.filter(\.isNumber)
        guard !wholeDigits.isEmpty || !fraction.isEmpty, fraction.allSatisfy(\.isNumber) else { return nil }
        // Group separators must split the whole part in threes ("1,234", not "12,34").
        let groups = whole.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "." || $0 == "," })
        if groups.count > 1 {
            guard (1...3).contains(groups[0].count), groups.dropFirst().allSatisfy({ $0.count == 3 }) else { return nil }
        }
        let padded = fraction + String(repeating: "0", count: digits - fraction.count)
        guard let value = Int((wholeDigits.isEmpty ? "0" : wholeDigits) + padded) else { return nil }
        return value
    }
}
