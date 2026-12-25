import SwiftUI

@main
struct MoneyOrganizerApp: App {
    @StateObject private var store = ProfilesStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
