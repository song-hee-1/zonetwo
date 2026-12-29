import SwiftUI
import Z2Core

@main
struct Z2TapWatchApp: App {
    @StateObject private var store = WatchWorkoutStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if store.isRunning {
                    WatchRunningPagerView()
                } else {
                    WatchReadyView()
                }
            }
            .environmentObject(store)
            .background(DS.Color.oled.ignoresSafeArea())
        }
    }
}
