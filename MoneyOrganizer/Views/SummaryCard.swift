import SwiftUI

/// The headline figure: what is left to save each month and its share of income.
struct SummaryCard: View {
    let budget: Budget

    private var isOverBudget: Bool { budget.monthlySavings < 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(isOverBudget ? "Over budget each month" : "Left to save each month")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(isOverBudget ? Color.red : Color.secondary)

            Text(Money.string(budget.monthlySavings))
                .font(.system(size: 46, weight: .bold, design: .rounded))
                .foregroundStyle(isOverBudget ? Color.red : Color.primary)
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .accessibilityIdentifier("savingsAmount")

            if let percentage = budget.savingsPercentage {
                Text("\(Money.percent(percentage)) of your income")
                    .font(.headline)
                    .foregroundStyle(isOverBudget ? Color.red : Color.primary)
                    .accessibilityIdentifier("savingsPercent")
            } else {
                Text("Enter your monthly income below to see what you can save.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("\(Money.string(budget.monthlyIncome)) in · \(Money.string(budget.totalOutflows)) out")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
                .accessibilityIdentifier("incomeMinusOutflows")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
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
    .background(Color(.systemGroupedBackground))
}
