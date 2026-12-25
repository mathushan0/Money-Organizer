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
        Form {
            Section("Expense") {
                TextField("Name (e.g. Rent)", text: $name)
                    .textInputAutocapitalization(.sentences)
                    .focused($focusedField, equals: .name)
                    .accessibilityIdentifier("expenseNameField")

                HStack(spacing: 6) {
                    Text(Money.symbol)
                        .foregroundStyle(.secondary)
                    TextField("0", text: $amountText)
                        .keyboardType(.decimalPad)
                        .focused($focusedField, equals: .amount)
                        .accessibilityIdentifier("expenseAmountField")
                    Text("per month")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            if expense != nil {
                Section {
                    Button("Delete expense", role: .destructive) {
                        onDelete?()
                        dismiss()
                    }
                    .accessibilityIdentifier("deleteExpenseButton")
                }
            }
        }
        .navigationTitle(expense == nil ? "Add expense" : "Edit expense")
        .navigationBarTitleDisplayMode(.inline)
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
