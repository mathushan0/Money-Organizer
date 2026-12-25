import SwiftUI

/// Debts: every card and loan in one list, plus a payoff plan that clears them fastest.
struct DebtsView: View {
    @EnvironmentObject private var store: ProfilesStore

    @State private var paymentText = ""
    @State private var debtSheet: DebtSheet?
    @State private var loaded = false
    @FocusState private var paymentFocused: Bool

    private var surplus: Double { Money.double(store.budget.monthlySavings) }
    private var totalMinimumsValue: Double { Money.double(store.totalMinimums) }
    private var payment: Double { Money.double(Money.parse(paymentText) ?? 0) }
    private var outcome: PayoffOutcome { PayoffCalculator.plan(debts: store.debts, monthlyPayment: payment) }

    /// What the user could sensibly put towards debt: their surplus, but never less than the minimums.
    private var suggestedPayment: Double {
        max(surplus, totalMinimumsValue)
    }

    var body: some View {
        NavigationStack {
            List {
                ScreenHeader(
                    symbol: "creditcard.fill",
                    title: "Debts",
                    subtitle: "Every card and loan in one place — and the fastest way out.",
                    fill: Theme.coral
                )
                .cartoonListRow()

                planCard
                    .cartoonListRow()

                paymentCard
                    .cartoonListRow()

                debtsHeader
                    .cartoonListRow()

                if store.debts.isEmpty {
                    emptyState
                        .cartoonListRow()
                } else {
                    ForEach(store.debts) { debt in
                        Button {
                            debtSheet = .edit(debt)
                        } label: {
                            DebtRow(debt: debt)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("debtRow-\(debt.name)")
                        .cartoonListRow()
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                store.deleteDebt(debt)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }

                Button {
                    debtSheet = .new
                } label: {
                    Label("Add debt", systemImage: "plus.circle.fill")
                }
                .buttonStyle(CartoonButtonStyle(fill: Theme.coral))
                .accessibilityIdentifier("addDebtButton")
                .cartoonListRow()
                .padding(.top, 4)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.cream.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { paymentFocused = false }
                        .accessibilityIdentifier("keyboardDone")
                }
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                if store.debtPayment > 0 {
                    paymentText = Money.inputText(store.debtPayment)
                } else if !store.debts.isEmpty, suggestedPayment > 0 {
                    paymentText = Money.inputText(Decimal(suggestedPayment))
                }
            }
            .onChange(of: paymentText) { _, newValue in
                store.debtPayment = Money.parse(newValue) ?? 0
            }
            .onChange(of: store.debts.count) { _, _ in
                // First debt added and nothing entered yet: start from what the budget allows.
                if paymentText.isEmpty, !store.debts.isEmpty, suggestedPayment > 0 {
                    paymentText = Money.inputText(Decimal(suggestedPayment))
                }
            }
            .sheet(item: $debtSheet) { sheet in
                NavigationStack {
                    switch sheet {
                    case .new:
                        DebtFormView(debt: nil) { name, balance, apr, minimum in
                            store.addDebt(Debt(name: name, balance: balance, apr: apr, minimumPayment: minimum))
                        }
                    case .edit(let debt):
                        DebtFormView(
                            debt: debt,
                            onSave: { name, balance, apr, minimum in
                                store.updateDebt(Debt(id: debt.id, name: name, balance: balance, apr: apr, minimumPayment: minimum))
                            },
                            onDelete: { store.deleteDebt(debt) }
                        )
                    }
                }
            }
        }
    }

    // MARK: - Plan card

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardLabel("Payoff plan", color: .white.opacity(0.85))

            if store.debts.isEmpty {
                Text("Add a debt and I'll map the fastest way out.")
                    .font(.cartoon(26))
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("debtPlanMonths")
                Text("Highest interest gets paid first, so you pay less overall.")
                    .font(.roundedBody(15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                switch outcome {
                case .plan(let plan):
                    Text(plan.months == 1 ? "Debt-free in 1 month" : "Debt-free in \(plan.months) months")
                        .font(.cartoon(30))
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("debtPlanMonths")
                    Text("\(Money.pence(plan.totalInterest)) interest · by \(MonthText.date(afterMonths: plan.months))")
                        .font(.roundedBody(15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                        .accessibilityIdentifier("debtPlanDetail")
                    Text("Highest interest first: \(orderText(for: plan))")
                        .font(.roundedBody(14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("debtPlanOrder")
                case .belowMinimums(let needed):
                    Text("That's under the minimums")
                        .font(.cartoon(26))
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("debtPlanMonths")
                    Text("The minimums add up to \(Money.string(needed)) a month. Pay at least that to make a dent.")
                        .font(.roundedBody(15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("debtPlanDetail")
                case .neverClears:
                    Text("Pop in a monthly payment")
                        .font(.cartoon(26))
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("debtPlanMonths")
                    Text("Enter how much you can put towards your debts each month to see when they hit zero.")
                        .font(.roundedBody(15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("debtPlanDetail")
                }

                HStack(spacing: 12) {
                    planStat("Owed now", Money.string(store.totalBalance))
                    planStat("Minimums", Money.string(store.totalMinimums))
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .cartoonCard(fill: Theme.grape)
    }

    private func planStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            CardLabel(label, color: .white.opacity(0.8))
            Text(value)
                .font(.roundedBody(19, weight: .heavy))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.14)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.35), lineWidth: 2))
    }

    private func orderText(for plan: PayoffPlan) -> String {
        let live = store.debts.filter { $0.balanceValue > 0.005 }
        let names = plan.order.compactMap { index in live.indices.contains(index) ? live[index].name : nil }
        return names.joined(separator: " → ")
    }

    // MARK: - Payment card

    private var paymentCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardLabel("Monthly payment towards debt")

            MoneyField(
                symbol: Money.symbol,
                text: $paymentText,
                suffix: "per month",
                identifier: "debtPaymentField",
                large: true
            )
            .focused($paymentFocused)

            if surplus > 0, !store.debts.isEmpty {
                ChipButton(
                    title: "Use my \(Money.string(suggestedPayment))/mo from Home",
                    fill: Theme.yellow
                ) {
                    paymentText = Money.inputText(Decimal(suggestedPayment))
                }
                .accessibilityIdentifier("debtUseSurplusButton")
            }

            Text(paymentHint)
                .font(.roundedBody(13, weight: .medium))
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("debtPaymentHint")
        }
        .padding(16)
        .cartoonCard()
    }

    private var paymentHint: String {
        guard !store.debts.isEmpty else {
            return "Once you add a debt, this is what you'd put towards it each month."
        }
        if surplus > 0 {
            return "Your income leaves \(Money.string(surplus)) a month after outflows. Pay more than the minimums to clear things faster."
        }
        if surplus < 0 {
            return "Your outflows are bigger than your income right now — check Home."
        }
        return "Add your income and outflows on Home to see what your salary allows."
    }

    // MARK: - Debt list

    private var debtsHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Your debts")
                .font(.cartoon(22))
                .foregroundStyle(Theme.ink)
            Spacer()
            Text(Money.string(store.totalBalance))
                .font(.roundedBody(20, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .accessibilityIdentifier("totalDebt")
        }
        .padding(.top, 10)
    }

    private var emptyState: some View {
        HStack(spacing: 12) {
            IconBadge(symbol: "creditcard.fill", fill: Theme.pink, size: 44)
            Text("No debts yet. Add a credit card, loan, overdraft or car finance below.")
                .font(.roundedBody(15, weight: .medium))
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cartoonCard()
    }
}

/// One debt in the list: name, balance, rate and minimum.
private struct DebtRow: View {
    let debt: Debt

    var body: some View {
        HStack(spacing: 12) {
            IconBadge(symbol: "creditcard.fill", fill: Theme.pink, size: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text(debt.name)
                    .font(.roundedBody(17, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                Text("\(Money.percent(debt.apr)) APR · min \(Money.string(debt.minimumPayment))/mo")
                    .font(.roundedBody(13, weight: .semibold))
                    .foregroundStyle(Theme.inkSoft)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(Money.string(debt.balance))
                    .font(.roundedBody(17, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
                Image(systemName: "pencil")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(Theme.inkSoft)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .cartoonCard(corner: 18)
        .contentShape(Rectangle())
    }
}

private enum DebtSheet: Identifiable {
    case new
    case edit(Debt)

    var id: String {
        switch self {
        case .new: return "new"
        case .edit(let debt): return debt.id.uuidString
        }
    }
}

#Preview {
    DebtsView()
        .environmentObject(ProfilesStore())
}
