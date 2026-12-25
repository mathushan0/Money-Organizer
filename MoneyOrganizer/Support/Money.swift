import Foundation

/// Money formatting and parsing used across the app.
/// To show another currency, change `currencyCode` and `symbol` here.
enum Money {
    static let currencyCode = "GBP"
    static let symbol = "£"

    /// "£1,250" or "£1,250.50". Negative amounts come out as "-£250".
    static func string(_ amount: Decimal) -> String {
        amount.formatted(.currency(code: currencyCode).precision(.fractionLength(0...2)))
    }

    /// Same as above for the doubles that come out of the calculators.
    static func string(_ amount: Double) -> String {
        string(Decimal(amount))
    }

    /// Always shows pence, e.g. "£2,713.10" — for calculated interest and repayments,
    /// so a result ending in a zero doesn't read like "£2,713.1".
    static func pence(_ amount: Double) -> String {
        amount.formatted(.currency(code: currencyCode).precision(.fractionLength(2)))
    }

    /// "45%", "46.7%" - at most one decimal place.
    static func percent(_ value: Double) -> String {
        var rounded = (value * 10).rounded() / 10
        if rounded == 0 { rounded = 0 } // turn a negative zero into a plain zero
        let text = String(format: "%.1f", rounded)
        return (text.hasSuffix(".0") ? String(text.dropLast(2)) : text) + "%"
    }

    /// Reads a typed amount such as "1,200.50" or "£300". Returns nil if it is not a number.
    static func parse(_ text: String) -> Decimal? {
        let cleaned = text
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: symbol, with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        return Decimal(string: cleaned, locale: Locale(identifier: "en_US_POSIX"))
    }

    /// A double parsed from typed text, for rates and other non-money numbers.
    static func parseDouble(_ text: String) -> Double? {
        guard let value = parse(text) else { return nil }
        return NSDecimalNumber(decimal: value).doubleValue
    }

    /// Plain text for an editable field: "3000" or "1250.5"; empty when the amount is zero.
    static func inputText(_ amount: Decimal) -> String {
        guard amount != 0 else { return "" }
        return "\(amount)"
    }

    /// Double value of a Decimal amount.
    static func double(_ amount: Decimal) -> Double {
        NSDecimalNumber(decimal: amount).doubleValue
    }
}
