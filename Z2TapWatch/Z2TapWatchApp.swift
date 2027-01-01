import SwiftUI
import Z2Core

@main
struct Z2TapWatchApp: App {
    @StateObject private var store = WatchWorkoutStore()

    var body: some Scene {
        WindowGroup {
            rootView
                .environmentObject(store)
                .background(DS.Color.oled.ignoresSafeArea())
        }
    }

    @ViewBuilder
    private var rootView: some View {
        #if DEBUG
        if let mode = debugPreviewMode {
            switch mode {
            case "live":
                WatchRunningPagerView(initialPage: 1)
                    .onAppear { store.applyDebugPreviewState() }
            case "controls":
                WatchRunningPagerView(initialPage: 0)
                    .onAppear { store.applyDebugPreviewState() }
            default:
                WatchReadyView()
            }
        } else {
            normalView
        }
        #else
        normalView
        #endif
    }

    @ViewBuilder
    private var normalView: some View {
        if store.isRunning {
            WatchRunningPagerView()
        } else {
            WatchReadyView()
        }
    }

    #if DEBUG
    private var debugPreviewMode: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "-previewScreen"), idx + 1 < args.count else { return nil }
        return args[idx + 1]
    }
    #endif
}
