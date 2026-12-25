import SwiftUI

/// The whole app: monthly income, the list of monthly outflows, and what is left to save.
struct ContentView: View {
    @StateObject private var store = BudgetStore()
    @State private var incomeText = ""
    @State private var expenseSheet: ExpenseSheet?
    @FocusState private var incomeFocused: Bool

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SummaryCard(budget: store.budget)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Section("Monthly income (take-home)") {
                    HStack(spacing: 6) {
                        Text(Money.symbol)
                            .foregroundStyle(.secondary)
                        TextField("0", text: $incomeText)
                            .keyboardType(.decimalPad)
                            .focused($incomeFocused)
                            .accessibilityIdentifier("incomeField")
                        Text("per month")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    if store.budget.expenses.isEmpty {
                        Text("No expenses yet. Add your rent, bills, food, subscriptions, transport…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.budget.expenses) { expense in
                            Button {
                                expenseSheet = .edit(expense)
                            } label: {
                                ExpenseRow(expense: expense)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("expenseRow-\(expense.name)")
                        }
                        .onDelete { offsets in
                            store.deleteExpenses(at: offsets)
                        }
                    }
                } header: {
                    HStack {
                        Text("Monthly outflows")
                        Spacer()
                        Text(Money.string(store.budget.totalOutflows))
                            .monospacedDigit()
                            .accessibilityIdentifier("totalOutflows")
                    }
                } footer: {
                    if !store.budget.expenses.isEmpty {
                        Text("Tap an expense to edit it. Swipe left to delete it.")
                    }
                }

                Section {
                    Button {
                        expenseSheet = .new
                    } label: {
                        Label("Add expense", systemImage: "plus.circle.fill")
                            .font(.body.weight(.medium))
                    }
                    .accessibilityIdentifier("addExpenseButton")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Money Organizer")
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { incomeFocused = false }
                        .accessibilityIdentifier("keyboardDone")
                }
            }
            .onAppear {
                incomeText = Money.inputText(store.budget.monthlyIncome)
            }
            .onChange(of: incomeText) { _, newValue in
                store.budget.monthlyIncome = Money.parse(newValue) ?? 0
            }
            .onChange(of: incomeFocused) { _, focused in
                // Tidy what was typed once the field loses focus, e.g. "3,000" becomes "3000".
                if !focused { incomeText = Money.inputText(store.budget.monthlyIncome) }
            }
            .sheet(item: $expenseSheet) { sheet in
                NavigationStack {
                    switch sheet {
                    case .new:
                        ExpenseFormView(expense: nil) { name, amount in
                            store.addExpense(name: name, amount: amount)
                        }
                    case .edit(let expense):
                        ExpenseFormView(
                            expense: expense,
                            onSave: { name, amount in
                                store.updateExpense(Expense(id: expense.id, name: name, amount: amount))
                            },
                            onDelete: { store.deleteExpense(expense) }
                        )
                    }
                }
            }
        }
    }
}

/// One row in the outflows list.
private struct ExpenseRow: View {
    let expense: Expense

    var body: some View {
        HStack {
            Text(expense.name)
                .foregroundStyle(.primary)
            Spacer()
            Text(Money.string(expense.amount))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}

/// Which expense sheet is open: a new expense, or an existing one being edited.
private enum ExpenseSheet: Identifiable {
    case new
    case edit(Expense)

    var id: String {
        switch self {
        case .new: return "new"
        case .edit(let expense): return expense.id.uuidString
        }
    }
}

#Preview {
    ContentView()
}
