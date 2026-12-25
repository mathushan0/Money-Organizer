import SwiftUI

/// Sheet for adding a debt or editing one, with a little "pay this one off" calculator.
struct DebtFormView: View {
    @Environment(\.dismiss) private var dismiss

    let debt: Debt?
    let onSave: (String, Decimal, Double, Decimal) -> Void
    var onDelete: (() -> Void)? = nil

    @State private var name: String
    @State private var balanceText: String
    @State private var aprText: String
    @State private var minimumText: String
    @State private var calcText: String

    private enum Field: Hashable { case name, balance, apr, minimum, calc }
    @FocusState private var focusedField: Field?

    init(debt: Debt?,
         onSave: @escaping (String, Decimal, Double, Decimal) -> Void,
         onDelete: (() -> Void)? = nil) {
        self.debt = debt
        self.onSave = onSave
        self.onDelete = onDelete
        _name = State(initialValue: debt?.name ?? "")
        _balanceText = State(initialValue: debt.map { Money.inputText($0.balance) } ?? "")
        _aprText = State(initialValue: debt.map { $0.apr == 0 ? "" : String(format: "%g", $0.apr) } ?? "")
        _minimumText = State(initialValue: debt.map { Money.inputText($0.minimumPayment) } ?? "")
        _calcText = State(initialValue: debt.map { Money.inputText($0.minimumPayment) } ?? "")
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var balance: Decimal? {
        guard let value = Money.parse(balanceText), value > 0 else { return nil }
        return value
    }

    private var apr: Double? {
        if aprText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return 0 }
        guard let value = Money.parseDouble(aprText), value >= 0 else { return nil }
        return value
    }

    private var minimum: Decimal? {
        if minimumText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return 0 }
        guard let value = Money.parse(minimumText), value >= 0 else { return nil }
        return value
    }

    private var canSave: Bool { !trimmedName.isEmpty && balance != nil && apr != nil && minimum != nil }

    private var calculatorDebt: Debt? {
        guard let balance, let apr else { return nil }
        return Debt(name: trimmedName, balance: balance, apr: apr, minimumPayment: 0)
    }

    private var calculatorPayment: Double {
        Money.double(Money.parse(calcText) ?? 0)
    }

    private var calculatorOutcome: PayoffOutcome? {
        guard let calculatorDebt, calculatorPayment > 0 else { return nil }
        return PayoffCalculator.plan(for: calculatorDebt, monthlyPayment: calculatorPayment)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    IconBadge(symbol: debt == nil ? "plus.circle.fill" : "creditcard.fill", fill: Theme.coral, size: 48)
                    Text(debt == nil ? "New debt" : "Edit this debt")
                        .font(.cartoon(22))
                        .foregroundStyle(Theme.ink)
                }
                .padding(.top, 6)

                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        CardLabel("Name")
                        TextField("e.g. Credit card", text: $name)
                            .textInputAutocapitalization(.sentences)
                            .font(.roundedBody(18, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.cream))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.ink, lineWidth: 2.5))
                            .focused($focusedField, equals: .name)
                            .accessibilityIdentifier("debtNameField")
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        CardLabel("Balance owed")
                        MoneyField(symbol: Money.symbol, text: $balanceText, identifier: "debtBalanceField", large: true)
                            .focused($focusedField, equals: .balance)
                    }

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            CardLabel("Interest (APR)")
                            MoneyField(symbol: "", text: $aprText, suffix: "%", identifier: "debtAPRField")
                                .focused($focusedField, equals: .apr)
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            CardLabel("Minimum paid")
                            MoneyField(symbol: Money.symbol, text: $minimumText, suffix: "/mo", identifier: "debtMinField")
                                .focused($focusedField, equals: .minimum)
                        }
                    }

                    Text("APR is the yearly interest rate your lender quotes. The minimum is the least they want each month.")
                        .font(.roundedBody(13, weight: .medium))
                        .foregroundStyle(Theme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .cartoonCard()

                payoffCard

                if debt != nil {
                    Button(role: .destructive) {
                        onDelete?()
                        dismiss()
                    } label: {
                        Label("Delete debt", systemImage: "trash.fill")
                    }
                    .buttonStyle(CartoonButtonStyle(fill: Theme.coral))
                    .accessibilityIdentifier("deleteDebtButton")
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 28)
        }
        .background(Theme.cream.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(debt == nil ? "Add debt" : "Edit debt")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.cream, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    guard let balance, let apr, let minimum else { return }
                    onSave(trimmedName, balance, apr, minimum)
                    dismiss()
                }
                .font(.roundedBody(17, weight: .heavy))
                .disabled(!canSave)
                .accessibilityIdentifier("saveDebtButton")
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
                    .accessibilityIdentifier("sheetKeyboardDone")
            }
        }
        .onAppear {
            if debt == nil { focusedField = .name }
        }
    }

    /// "What if I paid £X a month at this one?"
    private var payoffCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "flag.checkered")
                    .font(.system(size: 18, weight: .black))
                Text("Pay this one off")
                    .font(.cartoon(20))
            }
            .foregroundStyle(Theme.ink)

            MoneyField(
                symbol: Money.symbol,
                text: $calcText,
                suffix: "a month",
                identifier: "debtCalcPaymentField",
                fill: Theme.card,
                large: true
            )
            .focused($focusedField, equals: .calc)

            if let calculatorOutcome {
                switch calculatorOutcome {
                case .plan(let plan):
                    Text("\(MonthText.length(plan.months)) · \(Money.pence(plan.totalInterest)) interest")
                        .font(.roundedBody(18, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("debtCalcResult")
                    Text("Zero by \(MonthText.date(afterMonths: plan.months))")
                        .font(.roundedBody(14, weight: .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.75))
                        .accessibilityIdentifier("debtCalcDate")
                case .neverClears:
                    Text("That payment never clears it — try a bigger amount.")
                        .font(.roundedBody(15, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("debtCalcResult")
                case .belowMinimums:
                    Text("That payment never clears it — try a bigger amount.")
                        .font(.roundedBody(15, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("debtCalcResult")
                }
            } else {
                Text("Enter a monthly amount to see how long this one takes to clear.")
                    .font(.roundedBody(14, weight: .medium))
                    .foregroundStyle(Theme.ink.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("debtCalcResult")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .cartoonCard(fill: Theme.yellow)
    }
}

#Preview {
    NavigationStack {
        DebtFormView(
            debt: Debt(name: "Credit card", balance: 1200, apr: 24, minimumPayment: 25),
            onSave: { _, _, _, _ in },
            onDelete: {}
        )
    }
}
