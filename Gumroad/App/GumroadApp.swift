import SwiftUI

@main
struct GumroadApp: App {
    @StateObject private var store: GumroadStore

    init() {
        _ = NotificationManager.shared
        _store = StateObject(wrappedValue: GumroadStore())
    }

    var body: some Scene {
        WindowGroup {
            DashboardView()
                .environmentObject(store)
        }
    }
}
