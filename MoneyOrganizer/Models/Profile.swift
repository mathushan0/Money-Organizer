import SwiftUI

/// One person's complete set of figures: income and outflows, debts, savings goal.
/// Switching profile swaps every number in the app at once.
struct Profile: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    /// An emoji face shown in the profile's coloured circle.
    var avatar: String
    /// Index into `ProfileLook.colors`.
    var colorIndex: Int

    var budget = Budget()
    var debts: [Debt] = []
    var debtPayment: Decimal = 0
    var savingsGoal = SavingsGoal()
    var savingsMonthly: Decimal = 0
}

/// The look and limits shared by every profile.
enum ProfileLook {
    /// The most profiles the app will hold.
    static let maxProfiles = 5

    /// Emoji the user can pick as an avatar.
    static let avatars = ["🦊", "🐼", "🐸", "🦁", "🐙", "🐝", "🐳", "🦄"]

    /// Bright fills for the avatar circle, in profile-picker order.
    static let colors: [Color] = [
        Theme.yellow, Theme.coral, Theme.mint, Theme.sky, Theme.grape, Theme.pink, Theme.lime
    ]

    /// Pale versions of the same fills, for card backgrounds behind ink text.
    static let softColors: [Color] = [
        Color(hex: 0xFFF0BF), Color(hex: 0xFFD8D1), Color(hex: 0xC7F2E7), Color(hex: 0xCBE6FF),
        Color(hex: 0xDDD3FF), Color(hex: 0xFFD8E5), Color(hex: 0xE0F3C4)
    ]

    private static func wrap(_ index: Int, count: Int) -> Int {
        ((index % count) + count) % count
    }

    static func color(for index: Int) -> Color {
        colors[wrap(index, count: colors.count)]
    }

    static func softColor(for index: Int) -> Color {
        softColors[wrap(index, count: softColors.count)]
    }

    static func avatar(for index: Int) -> String {
        avatars[wrap(index, count: avatars.count)]
    }
}

/// Round emoji avatar on a coloured sticker disc.
struct ProfileAvatar: View {
    let profile: Profile
    var size: CGFloat = 48

    var body: some View {
        Text(profile.avatar.isEmpty ? "🙂" : profile.avatar)
            .font(.system(size: size * 0.52))
            .frame(width: size, height: size)
            .background(Circle().fill(ProfileLook.color(for: profile.colorIndex)))
            .overlay(Circle().strokeBorder(Theme.ink, lineWidth: max(2, size * 0.06)))
            .accessibilityHidden(true)
    }
}
