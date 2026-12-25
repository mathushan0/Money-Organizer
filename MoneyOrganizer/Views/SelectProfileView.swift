import SwiftUI

/// The "Select profile" picker shown when the app opens with more than one profile.
/// The last-used profile is marked so a single tap gets you back in.
struct SelectProfileView: View {
    @EnvironmentObject private var store: ProfilesStore

    var body: some View {
        ZStack {
            Theme.cream.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 14) {
                        IconBadge(symbol: "person.2.fill", fill: Theme.yellow)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Select profile")
                                .font(.cartoon(32))
                                .foregroundStyle(Theme.ink)
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityIdentifier("selectProfileTitle")
                            Text("Whose money are we sorting out?")
                                .font(.roundedBody(15, weight: .medium))
                                .foregroundStyle(Theme.inkSoft)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.top, 12)

                    ForEach(store.profiles) { profile in
                        Button {
                            store.switchTo(profile.id)
                        } label: {
                            profileCard(profile)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("profileChoice-\(profile.name)")
                    }

                    Text("Up to \(ProfileLook.maxProfiles) profiles, each with its own income, expenses, debts and savings goal. All stored on this device.")
                        .font(.roundedBody(13, weight: .medium))
                        .foregroundStyle(Theme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
    }

    private func profileCard(_ profile: Profile) -> some View {
        let isLastUsed = profile.id == store.activeID
        return HStack(spacing: 14) {
            ProfileAvatar(profile: profile, size: 56)

            VStack(alignment: .leading, spacing: 3) {
                Text(profile.name)
                    .font(.cartoon(22))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                if isLastUsed {
                    Text("LAST USED")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .kerning(1.1)
                        .foregroundStyle(Theme.ink)
                        .padding(.vertical, 3)
                        .padding(.horizontal, 8)
                        .background(Capsule().fill(Theme.yellow))
                        .overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 2))
                } else {
                    Text("Tap to open")
                        .font(.roundedBody(13, weight: .semibold))
                        .foregroundStyle(Theme.inkSoft)
                }
            }

            Spacer(minLength: 8)

            Image(systemName: "arrow.right.circle.fill")
                .font(.system(size: 30, weight: .black))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cartoonCard(fill: ProfileLook.softColor(for: profile.colorIndex))
        .contentShape(Rectangle())
    }
}

#Preview {
    let store = ProfilesStore()
    return SelectProfileView().environmentObject(store)
}
