import Foundation

/// Holds the budget in memory and saves it to the device (UserDefaults) on every change,
/// so the income and expenses are still there the next time the app opens.
@MainActor
final class BudgetStore: ObservableObject {
    @Published var budget: Budget {
        didSet { save() }
    }

    private let defaults: UserDefaults
    private static let storageKey = "money-organizer.budget.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        // The UI tests pass -reset-budget so each run starts from a clean slate.
        if ProcessInfo.processInfo.arguments.contains("-reset-budget") {
            defaults.removeObject(forKey: Self.storageKey)
        }

        if let data = defaults.data(forKey: Self.storageKey),
           let saved = try? JSONDecoder().decode(Budget.self, from: data) {
            budget = saved
        } else {
            budget = Budget()
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(budget) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    func addExpense(name: String, amount: Decimal) {
        budget.expenses.append(Expense(name: name, amount: amount))
    }

    func updateExpense(_ expense: Expense) {
        guard let index = budget.expenses.firstIndex(where: { $0.id == expense.id }) else { return }
        budget.expenses[index] = expense
    }

    func deleteExpense(_ expense: Expense) {
        budget.expenses.removeAll { $0.id == expense.id }
    }

    func deleteExpenses(at offsets: IndexSet) {
        budget.expenses.remove(atOffsets: offsets)
    }
}
