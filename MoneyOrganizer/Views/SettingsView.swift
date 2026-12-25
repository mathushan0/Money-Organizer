import SwiftUI

/// Settings: the profile list — switch, add (up to 5), rename and delete.
struct SettingsView: View {
    @EnvironmentObject private var store: ProfilesStore

    @State private var sheet: ProfileSheet?
    @State private var pendingDelete: Profile?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ScreenHeader(
                        symbol: "gearshape.fill",
                        title: "Settings",
                        subtitle: "One set of numbers per profile — yours, and a friend's.",
                        fill: Theme.pink
                    )

                    profilesCard

                    addCard

                    Text("Each profile keeps its own income, expenses, debts and savings goal. Everything is saved on this device only.")
                        .font(.roundedBody(13, weight: .medium))
                        .foregroundStyle(Theme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
            .background(Theme.cream.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $sheet) { sheet in
                NavigationStack {
                    switch sheet {
                    case .new:
                        ProfileFormView(profile: nil, suggested: store.suggestedLook()) { name, avatar, color in
                            store.addProfile(name: name, avatar: avatar, colorIndex: color)
                        }
                    case .edit(let profile):
                        ProfileFormView(profile: profile, suggested: store.suggestedLook()) { name, avatar, color in
                            store.updateProfile(profile.id, name: name, avatar: avatar, colorIndex: color)
                        }
                    }
                }
            }
            .confirmationDialog(
                "Delete \(pendingDelete?.name ?? "this profile")?",
                isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                titleVisibility: .visible,
                presenting: pendingDelete
            ) { profile in
                Button("Delete profile", role: .destructive) {
                    store.deleteProfile(profile.id)
                    pendingDelete = nil
                }
                Button("Cancel", role: .cancel) { pendingDelete = nil }
            } message: { profile in
                Text("Its income, expenses, debts and savings goal will be removed from this device.")
            }
        }
    }

    // MARK: - Profiles

    private var profilesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Profiles")
                    .font(.cartoon(22))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text("\(store.profiles.count) of \(ProfileLook.maxProfiles)")
                    .font(.roundedBody(15, weight: .heavy))
                    .foregroundStyle(Theme.inkSoft)
                    .accessibilityIdentifier("profileCount")
            }

            ForEach(store.profiles) { profile in
                profileRow(profile)
            }

            if store.profiles.count == 1 {
                Text("You can't delete your only profile.")
                    .font(.roundedBody(13, weight: .semibold))
                    .foregroundStyle(Theme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .cartoonCard()
    }

    private func profileRow(_ profile: Profile) -> some View {
        let isCurrent = profile.id == store.activeID
        return HStack(spacing: 10) {
            Button {
                store.switchTo(profile.id)
            } label: {
                HStack(spacing: 12) {
                    ProfileAvatar(profile: profile, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(profile.name)
                            .font(.roundedBody(18, weight: .heavy))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        Text(isCurrent ? "IN USE" : "Tap to switch")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .kerning(1.0)
                            .foregroundStyle(isCurrent ? Theme.ink : Theme.inkSoft)
                            .padding(.vertical, isCurrent ? 3 : 0)
                            .padding(.horizontal, isCurrent ? 8 : 0)
                            .background(
                                Capsule().fill(isCurrent ? ProfileLook.color(for: profile.colorIndex) : Color.clear)
                            )
                            .overlay(
                                Capsule().strokeBorder(isCurrent ? Theme.ink : Color.clear, lineWidth: 2)
                            )
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("profileRow-\(profile.name)")

            Button {
                sheet = .edit(profile)
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Theme.yellow))
                    .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2.5))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("editProfile-\(profile.name)")
            .accessibilityLabel("Edit \(profile.name)")

            Button {
                pendingDelete = profile
            } label: {
                Image(systemName: "trash.fill")
                    .font(.system(size: 15, weight: .black))
                    .foregroundStyle(store.profiles.count > 1 ? Theme.ink : Theme.ink.opacity(0.3))
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(store.profiles.count > 1 ? Theme.coral : Theme.ink.opacity(0.08)))
                    .overlay(Circle().strokeBorder(Theme.ink.opacity(store.profiles.count > 1 ? 1 : 0.25), lineWidth: 2.5))
            }
            .buttonStyle(.plain)
            .disabled(store.profiles.count <= 1)
            .accessibilityIdentifier("deleteProfile-\(profile.name)")
            .accessibilityLabel("Delete \(profile.name)")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isCurrent ? ProfileLook.softColor(for: profile.colorIndex) : Theme.cream)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.ink, lineWidth: 2.5)
        )
    }

    // MARK: - Add

    @ViewBuilder
    private var addCard: some View {
        if store.canAddProfile {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    sheet = .new
                } label: {
                    Label("Add profile", systemImage: "plus.circle.fill")
                }
                .buttonStyle(CartoonButtonStyle(fill: Theme.mint))
                .accessibilityIdentifier("addProfileButton")

                Text("A fresh, empty profile with its own income, outflows, debts and savings goal.")
                    .font(.roundedBody(13, weight: .medium))
                    .foregroundStyle(Theme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
            }
        } else {
            HStack(spacing: 12) {
                IconBadge(symbol: "lock.fill", fill: Theme.yellow, size: 42)
                Text("That's all \(ProfileLook.maxProfiles) profiles. Delete one to add another.")
                    .font(.roundedBody(15, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("profileLimitNote")
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cartoonCard(fill: Theme.card)
        }
    }
}

/// Which profile sheet is open: adding a new one, or editing an existing one.
private enum ProfileSheet: Identifiable {
    case new
    case edit(Profile)

    var id: String {
        switch self {
        case .new: return "new"
        case .edit(let profile): return profile.id.uuidString
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(ProfilesStore())
}
