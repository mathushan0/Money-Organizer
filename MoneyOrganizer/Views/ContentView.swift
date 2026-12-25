import SwiftUI

/// The five tabs of the app (iPhone only shows five, so Borrowing and Boost share Tools).
enum AppTab: Hashable {
    case home, debts, savings, tools, settings
}

/// Root of the app: Home, Debts, Savings, Tools and Settings (profiles).
/// On launch with more than one profile it starts with the "Select profile" picker.
struct ContentView: View {
    @EnvironmentObject private var store: ProfilesStore
    @State private var selection: AppTab = .home

    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: "house.fill", value: AppTab.home) {
                HomeView().id(store.activeID)
            }
            Tab("Debts", systemImage: "creditcard.fill", value: AppTab.debts) {
                DebtsView().id(store.activeID)
            }
            Tab("Savings", systemImage: "banknote.fill", value: AppTab.savings) {
                SavingsView().id(store.activeID)
            }
            Tab("Tools", systemImage: "wand.and.stars", value: AppTab.tools) {
                ToolsView().id(store.activeID)
            }
            Tab("Settings", systemImage: "gearshape.fill", value: AppTab.settings) {
                SettingsView().id(store.activeID)
            }
        }
        .tint(Theme.grape)
        .onChange(of: store.activeID) { _, _ in
            // A different profile has its own numbers from the top: go back to Home.
            selection = .home
        }
        .fullScreenCover(isPresented: $store.isChoosingProfile) {
            SelectProfileView()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(ProfilesStore())
}
