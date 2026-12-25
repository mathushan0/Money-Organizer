import Foundation

/// Holds every profile (each with its own budget, debts and savings goal), the one in use,
/// and saves the lot to the device (UserDefaults) whenever anything changes.
///
/// The screens read and write through the familiar shortcuts (`budget`, `debts`, `goal`, …),
/// which all point at the active profile.
@MainActor
final class ProfilesStore: ObservableObject {
    /// All profiles, in the order they show in the picker and Settings.
    @Published private(set) var profiles: [Profile] {
        didSet { save() }
    }

    /// The profile currently being used. Remembered across launches.
    @Published private(set) var activeID: UUID {
        didSet { save() }
    }

    /// Shown on launch when there is more than one profile to pick from.
    @Published var isChoosingProfile: Bool

    private let defaults: UserDefaults
    private static let storageKey = "money-organizer.profiles.v1"

    // Keys used by the single-budget version; read once to migrate into the first profile.
    private static let legacyBudgetKey = "money-organizer.budget.v1"
    private static let legacyDebtsKey = "money-organizer.debts.v1"
    private static let legacySavingsKey = "money-organizer.savings.v1"

    private struct Snapshot: Codable {
        var profiles: [Profile]
        var activeID: UUID
    }

    private struct LegacyDebts: Codable {
        var debts: [Debt]
        var monthlyPayment: Decimal
    }

    private struct LegacySavings: Codable {
        var goal: SavingsGoal
        var monthly: Decimal
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        // The UI tests pass -reset-money (or -reset-budget) so each run starts from a clean slate.
        if ResetFlag.isSet {
            for key in [Self.storageKey, Self.legacyBudgetKey, Self.legacyDebtsKey, Self.legacySavingsKey] {
                defaults.removeObject(forKey: key)
            }
        }

        var loadedProfiles: [Profile]
        var loadedActive: UUID
        var migrated = false

        if let data = defaults.data(forKey: Self.storageKey),
           let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data),
           !snapshot.profiles.isEmpty {
            loadedProfiles = snapshot.profiles
            loadedActive = snapshot.profiles.contains(where: { $0.id == snapshot.activeID })
                ? snapshot.activeID
                : snapshot.profiles[0].id
        } else if let legacy = Self.legacyProfile(from: defaults) {
            // First launch after the profiles update: the old single budget becomes profile one.
            loadedProfiles = [legacy]
            loadedActive = legacy.id
            migrated = true
        } else {
            let first = Profile(name: "Me", avatar: ProfileLook.avatar(for: 0), colorIndex: 0)
            loadedProfiles = [first]
            loadedActive = first.id
        }

        profiles = loadedProfiles
        activeID = loadedActive
        isChoosingProfile = loadedProfiles.count > 1

        if migrated {
            save()
            for key in [Self.legacyBudgetKey, Self.legacyDebtsKey, Self.legacySavingsKey] {
                defaults.removeObject(forKey: key)
            }
        } else if defaults.data(forKey: Self.storageKey) == nil {
            save()
        }
    }

    // MARK: - Saving

    private func save() {
        let snapshot = Snapshot(profiles: profiles, activeID: activeID)
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    /// Reads whatever the old single-budget app saved, if anything. Nil when there is none.
    private static func legacyProfile(from defaults: UserDefaults) -> Profile? {
        let budget = defaults.data(forKey: legacyBudgetKey).flatMap { try? JSONDecoder().decode(Budget.self, from: $0) }
        let debts = defaults.data(forKey: legacyDebtsKey).flatMap { try? JSONDecoder().decode(LegacyDebts.self, from: $0) }
        let savings = defaults.data(forKey: legacySavingsKey).flatMap { try? JSONDecoder().decode(LegacySavings.self, from: $0) }

        guard budget != nil || debts != nil || savings != nil else { return nil }

        return Profile(
            name: "Me",
            avatar: ProfileLook.avatar(for: 0),
            colorIndex: 0,
            budget: budget ?? Budget(),
            debts: debts?.debts ?? [],
            debtPayment: debts?.monthlyPayment ?? 0,
            savingsGoal: savings?.goal ?? SavingsGoal(),
            savingsMonthly: savings?.monthly ?? 0
        )
    }

    // MARK: - The active profile's numbers

    private var activeIndex: Int {
        profiles.firstIndex(where: { $0.id == activeID }) ?? 0
    }

    var activeProfile: Profile { profiles[activeIndex] }

    /// The active profile's income and outflows.
    var budget: Budget {
        get { activeProfile.budget }
        set { profiles[activeIndex].budget = newValue }
    }

    var debts: [Debt] {
        get { activeProfile.debts }
        set { profiles[activeIndex].debts = newValue }
    }

    var debtPayment: Decimal {
        get { activeProfile.debtPayment }
        set { profiles[activeIndex].debtPayment = newValue }
    }

    var goal: SavingsGoal {
        get { activeProfile.savingsGoal }
        set { profiles[activeIndex].savingsGoal = newValue }
    }

    var savingsMonthly: Decimal {
        get { activeProfile.savingsMonthly }
        set { profiles[activeIndex].savingsMonthly = newValue }
    }

    var totalBalance: Decimal { debts.reduce(0) { $0 + $1.balance } }
    var totalMinimums: Decimal { debts.reduce(0) { $0 + $1.minimumPayment } }

    // MARK: - Expenses

    func addExpense(name: String, amount: Decimal) {
        profiles[activeIndex].budget.expenses.append(Expense(name: name, amount: amount))
    }

    func updateExpense(_ expense: Expense) {
        guard let index = profiles[activeIndex].budget.expenses.firstIndex(where: { $0.id == expense.id }) else { return }
        profiles[activeIndex].budget.expenses[index] = expense
    }

    func deleteExpense(_ expense: Expense) {
        profiles[activeIndex].budget.expenses.removeAll { $0.id == expense.id }
    }

    func deleteExpenses(at offsets: IndexSet) {
        profiles[activeIndex].budget.expenses.remove(atOffsets: offsets)
    }

    // MARK: - Debts

    func addDebt(_ debt: Debt) {
        profiles[activeIndex].debts.append(debt)
    }

    func updateDebt(_ debt: Debt) {
        guard let index = profiles[activeIndex].debts.firstIndex(where: { $0.id == debt.id }) else { return }
        profiles[activeIndex].debts[index] = debt
    }

    func deleteDebt(_ debt: Debt) {
        profiles[activeIndex].debts.removeAll { $0.id == debt.id }
    }

    func deleteDebts(at offsets: IndexSet) {
        profiles[activeIndex].debts.remove(atOffsets: offsets)
    }

    // MARK: - Profiles

    var canAddProfile: Bool { profiles.count < ProfileLook.maxProfiles }

    /// Uses a profile and closes the launch picker. Unknown ids are ignored.
    func switchTo(_ id: UUID) {
        guard profiles.contains(where: { $0.id == id }) else { return }
        activeID = id
        isChoosingProfile = false
    }

    /// Adds an empty profile and makes it the active one. Returns nil at the 5-profile limit.
    @discardableResult
    func addProfile(name: String, avatar: String, colorIndex: Int) -> Profile? {
        guard canAddProfile else { return nil }
        let profile = Profile(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            avatar: avatar,
            colorIndex: colorIndex
        )
        profiles.append(profile)
        activeID = profile.id
        return profile
    }

    /// What the "new profile" form starts with: the next unused-ish avatar and colour.
    func suggestedLook() -> (avatar: String, colorIndex: Int) {
        let index = profiles.count
        return (ProfileLook.avatar(for: index), index % ProfileLook.colors.count)
    }

    func updateProfile(_ id: UUID, name: String, avatar: String, colorIndex: Int) {
        guard let index = profiles.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profiles[index].name = trimmed
        profiles[index].avatar = avatar
        profiles[index].colorIndex = colorIndex
    }

    /// Deletes a profile. Refuses the last one; deleting the active profile moves to a neighbour.
    @discardableResult
    func deleteProfile(_ id: UUID) -> Bool {
        guard profiles.count > 1, let index = profiles.firstIndex(where: { $0.id == id }) else { return false }
        profiles.remove(at: index)
        if activeID == id {
            activeID = profiles[min(index, profiles.count - 1)].id
        }
        return true
    }
}
