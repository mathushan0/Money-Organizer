import SwiftUI

/// Sheet for adding a new expense or editing (and deleting) an existing one.
struct ExpenseFormView: View {
    @Environment(\.dismiss) private var dismiss

    let expense: Expense?
    let onSave: (String, Decimal) -> Void
    var onDelete: (() -> Void)? = nil

    @State private var name: String
    @State private var amountText: String

    private enum Field: Hashable { case name, amount }
    @FocusState private var focusedField: Field?

    init(expense: Expense?,
         onSave: @escaping (String, Decimal) -> Void,
         onDelete: (() -> Void)? = nil) {
        self.expense = expense
        self.onSave = onSave
        self.onDelete = onDelete
        _name = State(initialValue: expense?.name ?? "")
        _amountText = State(initialValue: expense.map { Money.inputText($0.amount) } ?? "")
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var amount: Decimal? {
        guard let value = Money.parse(amountText), value > 0 else { return nil }
        return value
    }

    private var canSave: Bool { !trimmedName.isEmpty && amount != nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    IconBadge(symbol: expense == nil ? "plus.circle.fill" : "pencil.circle.fill", fill: Theme.yellow, size: 48)
                    Text(expense == nil ? "New monthly expense" : "Edit this expense")
                        .font(.cartoon(22))
                        .foregroundStyle(Theme.ink)
                }
                .padding(.top, 6)

                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        CardLabel("Name")
                        TextField("e.g. Rent", text: $name)
                            .textInputAutocapitalization(.sentences)
                            .font(.roundedBody(18, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.cream))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.ink, lineWidth: 2.5))
                            .focused($focusedField, equals: .name)
                            .accessibilityIdentifier("expenseNameField")
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        CardLabel("Amount per month")
                        MoneyField(
                            symbol: Money.symbol,
                            text: $amountText,
                            suffix: "per month",
                            identifier: "expenseAmountField",
                            large: true
                        )
                        .focused($focusedField, equals: .amount)
                    }
                }
                .padding(16)
                .cartoonCard()

                if expense != nil {
                    Button(role: .destructive) {
                        onDelete?()
                        dismiss()
                    } label: {
                        Label("Delete expense", systemImage: "trash.fill")
                    }
                    .buttonStyle(CartoonButtonStyle(fill: Theme.coral))
                    .accessibilityIdentifier("deleteExpenseButton")
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 28)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(expense == nil ? "Add expense" : "Edit expense")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.cream, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    guard let amount else { return }
                    onSave(trimmedName, amount)
                    dismiss()
                }
                .font(.roundedBody(17, weight: .heavy))
                .disabled(!canSave)
                .accessibilityIdentifier("saveExpenseButton")
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
        .onAppear {
            if expense == nil { focusedField = .name }
        }
    }
}

#Preview {
    NavigationStack {
        ExpenseFormView(expense: Expense(name: "Rent", amount: 1200), onSave: { _, _ in }, onDelete: {})
    }
}
