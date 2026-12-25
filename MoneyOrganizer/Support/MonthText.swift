import Foundation

/// Turns a number of months into a friendly "March 2028" style date and a length phrase.
enum MonthText {
    /// The calendar month `months` from now, e.g. "March 2028".
    static func date(afterMonths months: Int, from now: Date = Date()) -> String {
        let calendar = Calendar.current
        let target = calendar.date(byAdding: .month, value: max(months, 0), to: now) ?? now
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: target)
    }

    /// "1 month", "18 months", "2 years", "2 years 6 months".
    static func length(_ months: Int) -> String {
        if months < 12 { return months == 1 ? "1 month" : "\(months) months" }
        let years = months / 12
        let rest = months % 12
        let yearPart = years == 1 ? "1 year" : "\(years) years"
        if rest == 0 { return yearPart }
        let restPart = rest == 1 ? "1 month" : "\(rest) months"
        return "\(yearPart) \(restPart)"
    }

    /// "in 1 month", "in 18 months", "in 2 years 6 months".
    static func inLength(_ months: Int) -> String {
        "in " + length(months)
    }
}
