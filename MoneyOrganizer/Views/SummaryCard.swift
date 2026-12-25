import SwiftUI

/// The headline figure: what is left to save each month and its share of income.
struct SummaryCard: View {
    let budget: Budget

    private var isOverBudget: Bool { budget.monthlySavings < 0 }

    private var fill: Color { isOverBudget ? Theme.coral : Theme.yellow }

    private var shareLeft: Double {
        guard budget.monthlyIncome > 0 else { return 0 }
        return min(max(Money.double(budget.monthlySavings) / Money.double(budget.monthlyIncome), 0), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(isOverBudget ? "Over budget each month" : "Left to save each month")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .kerning(0.6)
                    .foregroundStyle(Theme.ink.opacity(0.78))
                Spacer()
                Image(systemName: isOverBudget ? "exclamationmark.triangle.fill" : "sparkles")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(Theme.ink)
            }

            Text(Money.string(budget.monthlySavings))
                .font(.cartoon(46))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .accessibilityIdentifier("savingsAmount")

            if let percentage = budget.savingsPercentage {
                Text("\(Money.percent(percentage)) of your income")
                    .font(.roundedBody(16, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .padding(.vertical, 5)
                    .padding(.horizontal, 12)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 2.5))
                    .accessibilityIdentifier("savingsPercent")
            } else {
                Text("Enter your monthly income below to see what you can save.")
                    .font(.roundedBody(15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if budget.monthlyIncome > 0 {
                ChunkyProgressBar(progress: shareLeft, fill: Theme.mint, track: Color.white.opacity(0.7))
                    .padding(.top, 4)
            }

            Text("\(Money.string(budget.monthlyIncome)) in · \(Money.string(budget.totalOutflows)) out")
                .font(.roundedBody(14, weight: .semibold))
                .foregroundStyle(Theme.ink.opacity(0.8))
                .padding(.top, 2)
                .accessibilityIdentifier("incomeMinusOutflows")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .cartoonCard(fill: fill)
    }
}

#Preview {
    VStack(spacing: 16) {
        SummaryCard(budget: Budget(
            monthlyIncome: 3000,
            expenses: [
                Expense(name: "Rent", amount: 1200),
                Expense(name: "Food", amount: 350)
            ]
        ))
        SummaryCard(budget: Budget(monthlyIncome: 1000, expenses: [Expense(name: "Rent", amount: 1500)]))
        SummaryCard(budget: Budget())
    }
    .padding()
    .background(Theme.cream)
}
