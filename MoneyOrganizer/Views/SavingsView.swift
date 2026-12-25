import SwiftUI

/// Savings: one goal, what you can put away each month, and how long it takes to get there.
struct SavingsView: View {
    @EnvironmentObject private var store: ProfilesStore

    @State private var nameText = ""
    @State private var targetText = ""
    @State private var savedText = ""
    @State private var monthlyText = ""
    @State private var loaded = false
    @FocusState private var focusedField: Field?

    private enum Field: Hashable { case name, target, saved, monthly }

    private var goal: SavingsGoal {
        SavingsGoal(name: nameText, target: Money.parse(targetText) ?? 0, saved: Money.parse(savedText) ?? 0)
    }

    private var surplus: Double { Money.double(store.budget.monthlySavings) }
    private var monthly: Double { Money.double(Money.parse(monthlyText) ?? 0) }

    private var months: Int? { goal.monthsToReach(monthly: monthly) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ScreenHeader(
                        symbol: "banknote.fill",
                        title: "Savings",
                        subtitle: "A goal, and the salary that gets you there.",
                        fill: Theme.mint
                    )

                    goalCard

                    fieldsCard

                    if goal.targetValue > 0, goal.remainingValue > 0.005 {
                        yearlyHint
                    }

                    if surplus > 0, abs(monthly - surplus) > 0.5 {
                        ChipButton(title: "Use my \(Money.string(surplus))/mo surplus from Home", fill: Theme.yellow) {
                            monthlyText = Money.inputText(Decimal(surplus))
                        }
                        .accessibilityIdentifier("savingsUseSurplusButton")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
            .background(Theme.cream.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                        .accessibilityIdentifier("keyboardDone")
                }
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                nameText = store.goal.name
                targetText = Money.inputText(store.goal.target)
                savedText = Money.inputText(store.goal.saved)
                if store.savingsMonthly > 0 {
                    monthlyText = Money.inputText(store.savingsMonthly)
                } else if surplus > 0 {
                    monthlyText = Money.inputText(Decimal(surplus))
                }
            }
            .onChange(of: nameText) { _, value in store.goal.name = value }
            .onChange(of: targetText) { _, value in store.goal.target = Money.parse(value) ?? 0 }
            .onChange(of: savedText) { _, value in store.goal.saved = Money.parse(value) ?? 0 }
            .onChange(of: monthlyText) { _, value in store.savingsMonthly = Money.parse(value) ?? 0 }
        }
    }

    // MARK: - Goal card

    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardLabel("Savings goal", color: Theme.ink.opacity(0.75))

            if goal.targetValue > 0 {
                ChunkyProgressBar(progress: goal.progress, fill: Theme.yellow, track: Color.white.opacity(0.65))
                Text("\(Money.string(goal.saved)) of \(Money.string(goal.target)) saved · \(Money.percent(goal.progressPercent))")
                    .font(.roundedBody(14, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier("savingsProgressLabel")
            } else {
                Text("No goal set yet")
                    .font(.roundedBody(14, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier("savingsProgressLabel")
            }

            Text(monthsHeadline)
                .font(.cartoon(30))
                .foregroundStyle(Theme.ink)
                .minimumScaleFactor(0.7)
                .lineLimit(2)
                .accessibilityIdentifier("savingsMonthsLabel")

            Text(detailLine)
                .font(.roundedBody(15, weight: .semibold))
                .foregroundStyle(Theme.ink.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("savingsDateLabel")

            if goal.targetValue > 0, goal.savedValue > 0, goal.savedValue < goal.targetValue {
                Text("\(Money.string(goal.remaining)) to go")
                    .font(.roundedBody(14, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier("savingsRemainingLabel")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .cartoonCard(fill: Theme.mint)
    }

    private var monthsHeadline: String {
        guard goal.targetValue > 0 else { return "What are you saving for?" }
        if goal.remainingValue <= 0.005 { return "Goal reached!" }
        guard let months else { return "Add a monthly amount" }
        if months == 1 { return "1 month to go" }
        return "\(months) months to go"
    }

    private var detailLine: String {
        guard goal.targetValue > 0 else {
            return "Set a target below — a holiday, a deposit, a rainy-day fund."
        }
        if goal.remainingValue <= 0.005 {
            return "You've got it — \(Money.string(goal.saved)) put aside for \(goal.name.isEmpty ? "this" : goal.name)."
        }
        guard monthly > 0 else {
            return "Enter what you can save each month below."
        }
        let label = goal.name.isEmpty ? "" : " for \(goal.name)"
        return "Saving \(Money.string(monthly)) a month\(label) · by \(MonthText.date(afterMonths: months ?? 0))"
    }

    private var yearlyHint: some View {
        HStack(spacing: 12) {
            IconBadge(symbol: "timer", fill: Theme.sky, size: 42)
            if let perMonth = goal.monthlyNeeded(inMonths: 12) {
                Text("Want it in 1 year? Save \(Money.string(perMonth)) a month.")
                    .font(.roundedBody(15, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("savingsYearlyHint")
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cartoonCard()
    }

    // MARK: - Fields

    private var fieldsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                CardLabel("What are you saving for?")
                TextField("e.g. Holiday", text: $nameText)
                    .textInputAutocapitalization(.sentences)
                    .font(.roundedBody(18, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.cream))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.ink, lineWidth: 2.5))
                    .focused($focusedField, equals: .name)
                    .accessibilityIdentifier("savingsGoalNameField")
            }

            VStack(alignment: .leading, spacing: 6) {
                CardLabel("Goal amount")
                MoneyField(symbol: Money.symbol, text: $targetText, identifier: "savingsTargetField", large: true)
                    .focused($focusedField, equals: .target)
            }

            VStack(alignment: .leading, spacing: 6) {
                CardLabel("Already saved")
                MoneyField(symbol: Money.symbol, text: $savedText, identifier: "savingsSavedField")
                    .focused($focusedField, equals: .saved)
            }

            VStack(alignment: .leading, spacing: 6) {
                CardLabel("Saving each month")
                MoneyField(symbol: Money.symbol, text: $monthlyText, suffix: "per month", identifier: "savingsMonthlyField", large: true)
                    .focused($focusedField, equals: .monthly)
                Text(surplus > 0
                     ? "Your income leaves \(Money.string(surplus)) a month after outflows — that's what this starts at."
                     : "Add your income and outflows on Home to see what your salary allows.")
                    .font(.roundedBody(13, weight: .medium))
                    .foregroundStyle(Theme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .cartoonCard()
    }
}

#Preview {
    SavingsView()
        .environmentObject(ProfilesStore())
}
