import SwiftUI

/// Sheet for adding a profile or changing an existing one's name, avatar and colour.
struct ProfileFormView: View {
    @Environment(\.dismiss) private var dismiss

    let profile: Profile?
    let onSave: (String, String, Int) -> Void

    @State private var name: String
    @State private var avatar: String
    @State private var colorIndex: Int

    init(profile: Profile?,
         suggested: (avatar: String, colorIndex: Int),
         onSave: @escaping (String, String, Int) -> Void) {
        self.profile = profile
        self.onSave = onSave
        _name = State(initialValue: profile?.name ?? "")
        _avatar = State(initialValue: profile?.avatar ?? suggested.avatar)
        _colorIndex = State(initialValue: profile?.colorIndex ?? suggested.colorIndex)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    IconBadge(symbol: profile == nil ? "person.fill.badge.plus" : "person.fill", fill: Theme.pink, size: 48)
                    Text(profile == nil ? "New profile" : "Edit profile")
                        .font(.cartoon(22))
                        .foregroundStyle(Theme.ink)
                }
                .padding(.top, 6)

                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        CardLabel("Name")
                        TextField("e.g. Sam", text: $name)
                            .textInputAutocapitalization(.words)
                            .font(.roundedBody(18, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.cream))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.ink, lineWidth: 2.5))
                            .accessibilityIdentifier("profileNameField")
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        CardLabel("Avatar")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(Array(ProfileLook.avatars.enumerated()), id: \.offset) { index, face in
                                    Button {
                                        avatar = face
                                    } label: {
                                        Text(face)
                                            .font(.system(size: 26))
                                            .frame(width: 48, height: 48)
                                            .background(Circle().fill(avatar == face ? ProfileLook.color(for: colorIndex) : Theme.cream))
                                            .overlay(Circle().strokeBorder(Theme.ink, lineWidth: avatar == face ? 3.5 : 2))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("profileAvatar-\(index)")
                                    .accessibilityLabel("Avatar \(index + 1)")
                                }
                            }
                            .padding(.vertical, 3)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        CardLabel("Colour")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(Array(ProfileLook.colors.enumerated()), id: \.offset) { index, colour in
                                    Button {
                                        colorIndex = index
                                    } label: {
                                        Circle()
                                            .fill(colour)
                                            .frame(width: 40, height: 40)
                                            .overlay(Circle().strokeBorder(Theme.ink, lineWidth: colorIndex == index ? 4 : 2))
                                            .padding(3)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("profileColor-\(index)")
                                    .accessibilityLabel("Colour \(index + 1)")
                                }
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
                .padding(16)
                .cartoonCard()

                // Live preview of how the profile will look.
                HStack(spacing: 14) {
                    Text(avatar)
                        .font(.system(size: 30))
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(ProfileLook.color(for: colorIndex)))
                        .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 3))
                    Text(trimmedName.isEmpty ? "Your profile" : trimmedName)
                        .font(.cartoon(24))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    Spacer()
                }
                .padding(16)
                .cartoonCard(fill: ProfileLook.softColor(for: colorIndex))
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 28)
        }
        .background(Theme.cream.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(profile == nil ? "Add profile" : "Edit profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.cream, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    onSave(trimmedName, avatar, colorIndex)
                    dismiss()
                }
                .font(.roundedBody(17, weight: .heavy))
                .disabled(trimmedName.isEmpty)
                .accessibilityIdentifier("saveProfileButton")
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProfileFormView(profile: nil, suggested: ("🐼", 1)) { _, _, _ in }
    }
}
