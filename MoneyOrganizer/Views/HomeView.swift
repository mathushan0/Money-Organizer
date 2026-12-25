import SwiftUI

/// Home: monthly income, the list of monthly outflows, and what is left to save.
struct HomeView: View {
    @EnvironmentObject private var store: ProfilesStore
    @State private var incomeText = ""
    @State private var expenseSheet: ExpenseSheet?
    @FocusState private var incomeFocused: Bool

    var body: some View {
        NavigationStack {
            List {
                ScreenHeader(
                    symbol: "banknote.fill",
                    title: "Money Organizer",
                    subtitle: "Know what's left before you spend it.",
                    fill: Theme.yellow
                )
                .cartoonListRow()

                SummaryCard(budget: store.budget)
                    .cartoonListRow()

                incomeCard
                    .cartoonListRow()

                outflowsHeader
                    .cartoonListRow()

                if store.budget.expenses.isEmpty {
                    emptyOutflows
                        .cartoonListRow()
                } else {
                    ForEach(store.budget.expenses) { expense in
                        Button {
                            expenseSheet = .edit(expense)
                        } label: {
                            ExpenseRow(expense: expense)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("expenseRow-\(expense.name)")
                        .cartoonListRow()
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                store.deleteExpense(expense)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }

                Button {
                    expenseSheet = .new
                } label: {
                    Label("Add expense", systemImage: "plus.circle.fill")
                }
                .buttonStyle(CartoonButtonStyle(fill: Theme.mint))
                .accessibilityIdentifier("addExpenseButton")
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

    private var incomeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardLabel("Monthly income (take-home)")
            MoneyField(
                symbol: Money.symbol,
                text: $incomeText,
                suffix: "per month",
                identifier: "incomeField",
                large: true
            )
            .focused($incomeFocused)
            Text("Your pay after tax — the money you actually budget with.")
                .font(.roundedBody(13, weight: .medium))
                .foregroundStyle(Theme.inkSoft)
        }
        .padding(16)
        .cartoonCard()
    }

    private var outflowsHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Monthly outflows")
                .font(.cartoon(22))
                .foregroundStyle(Theme.ink)
            Spacer()
            Text(Money.string(store.budget.totalOutflows))
                .font(.roundedBody(20, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .accessibilityIdentifier("totalOutflows")
        }
        .padding(.top, 10)
    }

    private var emptyOutflows: some View {
        HStack(spacing: 12) {
            IconBadge(symbol: "tray.fill", fill: Theme.sky, size: 44)
            Text("No expenses yet. Add your rent, bills, food, subscriptions, transport…")
                .font(.roundedBody(15, weight: .medium))
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cartoonCard(fill: Theme.card)
    }
}

/// One row in the outflows list: a little sticker card with a coloured initial.
private struct ExpenseRow: View {
    let expense: Expense

    private var initial: String {
        String(expense.name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased()
    }

    private var badgeColor: Color {
        let palette: [Color] = [Theme.yellow, Theme.mint, Theme.sky, Theme.pink, Theme.lime, Theme.coral]
        let sum = expense.name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return palette[sum % palette.count]
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(initial.isEmpty ? "?" : initial)
                .font(.cartoon(18))
                .foregroundStyle(Theme.ink)
                .frame(width: 40, height: 40)
                .background(Circle().fill(badgeColor))
                .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2.5))

            Text(expense.name)
                .font(.roundedBody(17, weight: .bold))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)

            Spacer(minLength: 8)

            Text(Money.string(expense.amount))
                .font(.roundedBody(17, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()

            Image(systemName: "pencil")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Theme.inkSoft)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .cartoonCard(corner: 18)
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
    HomeView()
        .environmentObject(ProfilesStore())
}
