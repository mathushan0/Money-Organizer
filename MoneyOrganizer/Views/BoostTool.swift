import SwiftUI

/// Boost: the 50/30/20 rule read from your real budget, plus a quick "what if I cut this expense?".
/// Lives inside the Tools tab.
struct BoostTool: View {
    @EnvironmentObject private var store: ProfilesStore

    @State private var selectedExpenseID: UUID?
    @State private var cutText = "50"
    @State private var loaded = false
    @FocusState private var cutFocused: Bool

    private var budget: Budget { store.budget }
    private var income: Double { Money.double(budget.monthlyIncome) }
    private var outflows: Double { Money.double(budget.totalOutflows) }
    private var surplus: Double { Money.double(budget.monthlySavings) }

    private var selectedExpense: Expense? {
        budget.expenses.first(where: { $0.id == selectedExpenseID }) ?? budget.expenses.first
    }

    private var cut: Double { Money.double(Money.parse(cutText) ?? 0) }
    private var newMonthlySavings: Double { surplus + cut }
    private var yearlyExtra: Double { cut * 12 }
    private var newPercentage: Double? {
        guard income > 0 else { return nil }
        return newMonthlySavings / income * 100
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ruleCard
            whatIfCard
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { cutFocused = false }
                    .accessibilityIdentifier("keyboardDone")
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            selectedExpenseID = budget.expenses.first?.id
        }
        .onChange(of: budget.expenses) { _, expenses in
            if selectedExpenseID == nil || !expenses.contains(where: { $0.id == selectedExpenseID }) {
                selectedExpenseID = expenses.first?.id
            }
        }
    }

    // MARK: - 50 / 30 / 20

    private var ruleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "chart.pie.fill")
                    .font(.system(size: 18, weight: .black))
                Text("The 50 / 30 / 20 rule")
                    .font(.cartoon(20))
            }
            .foregroundStyle(Theme.ink)

            Text("A simple guide: half of your take-home on needs, 30% on wants, 20% saved.")
                .font(.roundedBody(14, weight: .medium))
                .foregroundStyle(Theme.ink.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)

            if income > 0 {
                ruleBar

                ruleRow(label: "Needs", percent: "50%", amount: income * 0.5, color: Theme.yellow, id: "ruleNeeds")
                ruleRow(label: "Wants", percent: "30%", amount: income * 0.3, color: Theme.pink, id: "ruleWants")
                ruleRow(label: "Save", percent: "20%", amount: income * 0.2, color: Theme.mint, id: "ruleSave")
            }

            Text(verdict)
                .font(.roundedBody(15, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
                .accessibilityIdentifier("ruleVerdict")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .cartoonCard()
    }

    private var ruleBar: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                Rectangle().fill(Theme.yellow).frame(width: geo.size.width * 0.5)
                Rectangle().fill(Theme.pink).frame(width: geo.size.width * 0.3)
                Rectangle().fill(Theme.mint).frame(width: geo.size.width * 0.2)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.ink, lineWidth: 2.5))
        }
        .frame(height: 22)
        .padding(.vertical, 4)
    }

    private func ruleRow(label: String, percent: String, amount: Double, color: Color, id: String) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(color)
                .frame(width: 18, height: 18)
                .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2))
            Text("\(label) · \(percent)")
                .font(.roundedBody(16, weight: .bold))
                .foregroundStyle(Theme.ink)
            Spacer()
            Text(Money.string(amount))
                .font(.roundedBody(18, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .accessibilityIdentifier(id)
        }
    }

    private var verdict: String {
        guard income > 0 else {
            return "Enter your income on Home and this fills itself in."
        }
        let percentage = budget.savingsPercentage ?? 0
        let outflowShare = outflows / income * 100
        if percentage >= 20 {
            return "You're left with \(Money.string(surplus)) a month (\(Money.percent(percentage))). That beats the 20% savings guide."
        } else if outflowShare <= 80 {
            return "Your outflows are \(Money.string(outflows)) (\(Money.percent(outflowShare)) of income) — inside the 80% guide for needs and wants. You're saving \(Money.percent(percentage))."
        } else {
            return "Your outflows are \(Money.string(outflows)) (\(Money.percent(outflowShare)) of income) — above the 80% guide for needs and wants."
        }
    }

    // MARK: - What if

    private var whatIfCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "scissors")
                    .font(.system(size: 18, weight: .black))
                Text("What if I cut an expense?")
                    .font(.cartoon(20))
            }
            .foregroundStyle(Theme.ink)

            if budget.expenses.isEmpty {
                Text("Add an expense on Home first, then come back and try cutting it.")
                    .font(.roundedBody(15, weight: .semibold))
                    .foregroundStyle(Theme.ink.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("whatIfEmpty")
            } else {
                CardLabel("Which expense?")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(budget.expenses) { expense in
                            ChipButton(
                                title: expense.name,
                                fill: Theme.card,
                                isSelected: selectedExpense?.id == expense.id
                            ) {
                                selectedExpenseID = expense.id
                            }
                            .accessibilityIdentifier("whatIfExpense-\(expense.name)")
                        }
                    }
                    .padding(.vertical, 2)
                }

                CardLabel("Cut it by")
                MoneyField(
                    symbol: Money.symbol,
                    text: $cutText,
                    suffix: "a month",
                    identifier: "whatIfAmountField",
                    fill: Theme.card,
                    large: true
                )
                .focused($cutFocused)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Money.string(newMonthlySavings))
                        .font(.cartoon(34))
                        .foregroundStyle(Theme.ink)
                        .monospacedDigit()
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                        .accessibilityIdentifier("whatIfNewSavings")
                    Text("left to save each month")
                        .font(.roundedBody(15, weight: .bold))
                        .foregroundStyle(Theme.ink.opacity(0.8))
                }

                Text("That's \(Money.string(yearlyExtra)) more a year.")
                    .font(.roundedBody(17, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier("whatIfYearly")

                if let percentage = newPercentage {
                    Text("\(Money.percent(percentage)) of your income, instead of \(Money.percent(budget.savingsPercentage ?? 0)).")
                        .font(.roundedBody(14, weight: .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.8))
                        .accessibilityIdentifier("whatIfPercent")
                }

                if let expense = selectedExpense, cut > Money.double(expense.amount) {
                    Text("That's more than \(expense.name) costs — try no more than \(Money.string(expense.amount)).")
                        .font(.roundedBody(13, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .cartoonCard(fill: Theme.yellow)
    }
}

#Preview {
    BoostTool().padding(18).background(Theme.cream)
        .environmentObject(ProfilesStore())
}
