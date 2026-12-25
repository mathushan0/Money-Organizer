import Foundation

/// One thing owed: a credit card, a loan, an overdraft, a car on finance.
struct Debt: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var balance: Decimal
    /// Annual percentage rate (interest), e.g. 24.9 for 24.9%.
    var apr: Double
    /// The least the lender wants each month.
    var minimumPayment: Decimal

    var balanceValue: Double { NSDecimalNumber(decimal: balance).doubleValue }
    var minimumValue: Double { NSDecimalNumber(decimal: minimumPayment).doubleValue }
}

/// What the payoff simulation found.
struct PayoffPlan: Equatable {
    /// Number of monthly payments until everything is at zero.
    var months: Int
    /// Interest paid over the whole plan.
    var totalInterest: Double
    /// Everything paid back, balance plus interest.
    var totalPaid: Double
    /// Indices of the debts, highest interest first: the order they get cleared in.
    var order: [Int]
}

/// The result of asking "what happens if I pay this much a month?".
enum PayoffOutcome: Equatable {
    case plan(PayoffPlan)
    /// The payment does not even cover the sum of the minimums.
    case belowMinimums(needed: Double)
    /// The payment never gets the balance down (it only covers interest, or is zero).
    case neverClears
}

/// Monthly payoff simulation: interest is added each month, every debt gets its minimum,
/// and whatever is left over goes to the highest-interest debt first (the "avalanche").
enum PayoffCalculator {
    /// Simulates paying `payment` a month across all the balances. `nil` if it never clears.
    static func simulate(balances: [Double], aprs: [Double], minimums: [Double], payment: Double) -> PayoffPlan? {
        guard !balances.isEmpty, payment > 0 else { return nil }
        let live = balances.indices.filter { balances[$0] > 0.005 }
        guard !live.isEmpty else { return nil }

        let totalMin = live.reduce(0.0) { $0 + max(minimums[$1], 0) }
        guard payment >= totalMin - 0.005 else { return nil }

        var b = balances
        let rates = aprs.map { $0 / 100 / 12 }
        let order = live.sorted { rates[$0] > rates[$1] }

        var months = 0
        var totalInterest = 0.0
        var totalPaid = 0.0

        while b.contains(where: { $0 > 0.005 }) && months < 1200 {
            months += 1
            for i in b.indices where b[i] > 0.005 {
                let interest = b[i] * rates[i]
                b[i] += interest
                totalInterest += interest
            }

            var available = payment
            for i in b.indices where b[i] > 0.005 {
                let pay = min(max(minimums[i], 0), b[i])
                b[i] -= pay
                available -= pay
            }
            guard available >= -0.01 else { return nil }
            for i in order where available > 0.005 {
                let pay = min(available, b[i])
                b[i] -= pay
                available -= pay
            }
            totalPaid += payment - max(available, 0)
        }

        guard !b.contains(where: { $0 > 0.005 }) else { return nil }
        return PayoffPlan(months: months, totalInterest: totalInterest, totalPaid: totalPaid, order: order)
    }

    /// A plan for the whole debt list.
    static func plan(debts: [Debt], monthlyPayment: Double) -> PayoffOutcome {
        let live = debts.filter { $0.balanceValue > 0.005 }
        guard !live.isEmpty, monthlyPayment > 0 else { return .neverClears }
        let totalMin = live.reduce(0.0) { $0 + max($1.minimumValue, 0) }
        guard monthlyPayment >= totalMin - 0.005 else { return .belowMinimums(needed: totalMin) }
        guard let plan = simulate(
            balances: live.map(\.balanceValue),
            aprs: live.map(\.apr),
            minimums: live.map(\.minimumValue),
            payment: monthlyPayment
        ) else { return .neverClears }
        return .plan(plan)
    }

    /// A plan for one debt on its own, ignoring its minimum (you can pay any amount).
    static func plan(for debt: Debt, monthlyPayment: Double) -> PayoffOutcome {
        guard debt.balanceValue > 0.005, monthlyPayment > 0 else { return .neverClears }
        guard let plan = simulate(
            balances: [debt.balanceValue],
            aprs: [debt.apr],
            minimums: [0],
            payment: monthlyPayment
        ) else { return .neverClears }
        return .plan(plan)
    }
}
