import SwiftUI
import Z2Core

@main
struct Z2TapApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            TabView {
                HomeView()
                    .tabItem { Label("tab.home", systemImage: "chart.bar.fill") }

                SettingsView()
                    .tabItem { Label("tab.settings", systemImage: "gearshape.fill") }
            }
            .environmentObject(store)
            .tint(DS.Color.zone2iOS)
            .task { await store.bootstrap() }
        }
    }
}
