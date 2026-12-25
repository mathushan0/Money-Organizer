import Foundation

/// One monthly outgoing, such as Rent or Food.
struct Expense: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var amount: Decimal
}

/// Everything the app saves: monthly take-home income and the list of outflows.
struct Budget: Codable, Equatable {
    var monthlyIncome: Decimal = 0
    var expenses: [Expense] = []

    /// Sum of all monthly outflows.
    var totalOutflows: Decimal {
        expenses.reduce(0) { $0 + $1.amount }
    }

    /// What is left to save each month: income minus outflows. Negative means over budget.
    var monthlySavings: Decimal {
        monthlyIncome - totalOutflows
    }

    /// Share of take-home income left to save, as a percentage (for example 45 for 45%).
    /// `nil` until an income above zero has been entered.
    var savingsPercentage: Double? {
        guard monthlyIncome > 0 else { return nil }
        let percentage = monthlySavings / monthlyIncome * 100
        return NSDecimalNumber(decimal: percentage).doubleValue
    }
}
