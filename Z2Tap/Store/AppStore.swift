import Foundation
import Z2Core

/// Single source of truth for the iOS app.
/// Coordinates local settings, HealthKit workout summaries, WatchConnectivity sync, and Tip Jar.
@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var settings: Z2Settings
    @Published private(set) var summaries: [WorkoutZoneSummary]
    @Published private(set) var isRefreshing = false

    let tipJar = TipJarService()

    private let health = HealthService()
    private let watchSync = WatchSyncService()
    private let cache = ZoneSummaryCache()
    private let settingsKey = "z2tap_settings_v1"
    private var restingHR: Double = 60.0

    init() {
        if let data = UserDefaults.standard.data(forKey: settingsKey),
           let saved = try? JSONDecoder().decode(Z2Settings.self, from: data) {
            self.settings = saved
        } else {
            self.settings = Z2Settings()
        }
        self.summaries = cache.all()
        watchSync.activate()
        watchSync.push(settings)
    }

    func bootstrap() async {
        await tipJar.loadProducts()
        guard await health.requestAuthorization() else { return }

        if let profile = await health.fetchProfile() {
            restingHR = profile.restingHR
            let autoCeiling = ZoneCalculator.ceilingBPM(age: profile.age, restingHR: profile.restingHR)
            updateSettings { s in
                s.restingHR = profile.restingHR
                s.autoCalculatedCeilingBPM = autoCeiling
                if s.ceilingSource == .autoHealth { s.ceilingBPM = autoCeiling }
            }
        }
        await refreshWorkouts()
    }

    func refreshWorkouts() async {
        isRefreshing = true
        defer { isRefreshing = false }
        summaries = await health.syncSummaries(cache: cache, ceilingBPM: settings.ceilingBPM, restingHR: restingHR)
    }

    func periodStats(for period: AggregationPeriod) -> PeriodStats {
        WorkoutStats.aggregate(summaries: summaries, period: period)
    }

    func updateSettings(_ mutate: (inout Z2Settings) -> Void) {
        let oldCeiling = settings.ceilingBPM
        var next = settings
        mutate(&next)
        next.ceilingBPM = Z2Settings.clampCeiling(next.ceilingBPM)
        next.weeklyGoalMinutes = Z2Settings.clampWeeklyGoal(next.weeklyGoalMinutes)

        settings = next
        if let data = try? JSONEncoder().encode(next) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
        watchSync.push(next)

        if next.ceilingBPM != oldCeiling {
            cache.clear()
            Task { await refreshWorkouts() }
        }
    }

    func adjustCeiling(by delta: Int) {
        updateSettings { s in
            s.ceilingBPM = Z2Settings.clampCeiling(s.ceilingBPM + delta)
            s.ceilingSource = .manual
            s.agePresetIndex = nil
        }
    }

    func applyAgePreset(_ preset: ZoneCalculator.AgePreset) {
        updateSettings { s in
            s.ceilingBPM = preset.ceilingBPM
            s.ceilingSource = .agePreset
            s.agePresetIndex = preset.id
        }
    }

    func resetToAutoCeiling() {
        updateSettings { s in
            s.ceilingBPM = s.autoCalculatedCeilingBPM
            s.ceilingSource = .autoHealth
            s.agePresetIndex = nil
        }
    }
}
