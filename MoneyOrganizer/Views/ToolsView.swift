import SwiftUI

/// Tools: the extra what-if calculators — Borrowing (mortgage + car finance) and Boost (50/30/20 + cutting an expense).
struct ToolsView: View {
    enum Tool: String, CaseIterable, Hashable {
        case borrowing = "Borrowing"
        case boost = "Boost"

        var icon: String { self == .borrowing ? "building.columns.fill" : "sparkles" }
    }

    @State private var tool: Tool = .borrowing

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ScreenHeader(
                        symbol: "wand.and.stars",
                        title: "Tools",
                        subtitle: "What a loan costs, and what a small change saves.",
                        fill: Theme.sky
                    )

                    HStack(spacing: 10) {
                        ForEach(Tool.allCases, id: \.self) { option in
                            Button {
                                tool = option
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: option.icon)
                                    Text(option.rawValue)
                                }
                                .font(.roundedBody(16, weight: .heavy))
                                .foregroundStyle(tool == option ? Theme.ink : Theme.inkSoft)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(tool == option ? Theme.yellow : Theme.card)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(Theme.ink, lineWidth: 2.5)
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("tool-\(option == .borrowing ? "borrowing" : "boost")")
                        }
                    }

                    switch tool {
                    case .borrowing:
                        BorrowTool()
                    case .boost:
                        BoostTool()
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
            .background(Theme.cream.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

#Preview {
    ToolsView()
        .environmentObject(ProfilesStore())
}
