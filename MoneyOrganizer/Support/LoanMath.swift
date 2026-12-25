import Foundation

/// Monthly repayment maths for a fixed-rate loan (mortgage or car finance).
enum LoanMath {
    /// Monthly repayment for a loan of `principal` over `months` at `annualRatePercent`.
    /// A 0% rate simply divides the loan by the number of months.
    static func monthlyPayment(principal: Double, annualRatePercent: Double, months: Int) -> Double? {
        guard principal > 0, months > 0, annualRatePercent >= 0 else { return nil }
        guard annualRatePercent > 0 else { return principal / Double(months) }
        let monthlyRate = annualRatePercent / 100 / 12
        let growth = pow(1 + monthlyRate, Double(months))
        return principal * monthlyRate * growth / (growth - 1)
    }
}

/// The numbers behind a mortgage or car-finance quote.
struct LoanQuote: Equatable {
    let loan: Double
    let monthlyPayment: Double
    let totalInterest: Double
    let totalCost: Double
    let months: Int
}

enum LoanCalculator {
    static func quote(price: Double, deposit: Double, annualRatePercent: Double, months: Int) -> LoanQuote? {
        guard price > 0, months > 0 else { return nil }
        let loan = max(price - max(deposit, 0), 0)
        guard loan > 0 else { return nil }
        guard let monthly = LoanMath.monthlyPayment(principal: loan, annualRatePercent: annualRatePercent, months: months) else {
            return nil
        }
        let totalPaid = monthly * Double(months)
        return LoanQuote(
            loan: loan,
            monthlyPayment: monthly,
            totalInterest: totalPaid - loan,
            totalCost: totalPaid + max(deposit, 0),
            months: months
        )
    }
}
