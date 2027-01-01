import Foundation
import HealthKit
import WatchConnectivity
import WatchKit
import Z2Core

/// Single source of truth for the standalone watchOS app.
/// Manages HKWorkoutSession (running, strength, walking, cycling, cardio), live HR/calories, WatchConnectivity sync, and `CeilingAlertEngine`.
@MainActor
final class WatchWorkoutStore: NSObject, ObservableObject {
    @Published private(set) var settings: Z2Settings
    @Published private(set) var isRunning = false
    @Published private(set) var isPaused = false
    @Published private(set) var currentBPM: Int = 0
    @Published private(set) var currentZone: HeartRateZone = .zone2
    @Published private(set) var elapsedSeconds: TimeInterval = 0
    @Published private(set) var activeCalories: Int = 0

    private let healthStore = HKHealthStore()
    private let alertEngine = CeilingAlertEngine()
    private let alertPlayer = WatchAlertPlayer()
    private let settingsKey = "z2tap_watch_settings_v1"

    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var timer: Timer?

    override init() {
        if let data = UserDefaults.standard.data(forKey: settingsKey),
           let saved = try? JSONDecoder().decode(Z2Settings.self, from: data) {
            self.settings = saved
        } else {
            self.settings = Z2Settings()
        }
        super.init()
        alertEngine.updatePolicy(AlertPolicy(settings: settings))
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    func selectWorkoutKind(_ kind: WorkoutKind) {
        guard settings.selectedWorkoutKind != kind else { return }
        var next = settings
        next.selectedWorkoutKind = kind
        applySyncedSettings(next)
        WKInterfaceDevice.current().play(.click)
    }

    func cycleWorkoutKind() {
        selectWorkoutKind(settings.selectedWorkoutKind.nextWatchSelectable())
    }

    #if DEBUG
    func applyDebugPreviewState() {
        isRunning = true
        isPaused = false
        currentBPM = 142
        currentZone = .zone2
        elapsedSeconds = 12 * 60 + 34
        activeCalories = 185
    }
    #endif

    func startRun() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }

        let read: Set<HKObjectType> = [
            HKQuantityType(.heartRate),
            HKQuantityType(.distanceWalkingRunning),
            HKQuantityType(.activeEnergyBurned)
        ]
        let share: Set<HKSampleType> = [
            HKObjectType.workoutType(),
            HKQuantityType(.heartRate),
            HKQuantityType(.distanceWalkingRunning),
            HKQuantityType(.activeEnergyBurned)
        ]
        _ = try? await healthStore.requestAuthorization(toShare: share, read: read)

        let config = makeWorkoutConfiguration(for: settings.selectedWorkoutKind)

        do {
            let workoutSession = try HKWorkoutSession(healthStore: healthStore, configuration: config)
            let liveBuilder = workoutSession.associatedWorkoutBuilder()
            liveBuilder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: config)
            workoutSession.delegate = self
            liveBuilder.delegate = self

            session = workoutSession
            builder = liveBuilder
            alertEngine.reset()
            alertEngine.updatePolicy(AlertPolicy(settings: settings))
            alertPlayer.prepareAudio()

            let now = Date()
            elapsedSeconds = 0
            activeCalories = 0
            currentBPM = 0
            currentZone = .zone2
            isPaused = false
            isRunning = true

            workoutSession.startActivity(with: now)
            try await liveBuilder.beginCollection(at: now)
            startTimer()
        } catch {
            isRunning = false
        }
    }

    func togglePause() {
        if isPaused { session?.resume(); isPaused = false }
        else { session?.pause(); isPaused = true }
    }

    func endRun() {
        timer?.invalidate(); timer = nil
        session?.end()
        isRunning = false; isPaused = false

        let discard = settings.alertOnlyMode
        let activeBuilder = builder
        session = nil; builder = nil

        Task {
            if discard {
                activeBuilder?.discardWorkout()
            } else {
                try? await activeBuilder?.endCollection(at: Date())
                _ = try? await activeBuilder?.finishWorkout()
            }
            alertPlayer.deactivateAudio()
        }
    }

    var formattedElapsed: String {
        let total = Int(elapsedSeconds)
        if total >= 3600 {
            return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
        }
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    private func makeWorkoutConfiguration(for kind: WorkoutKind) -> HKWorkoutConfiguration {
        let config = HKWorkoutConfiguration()
        switch kind {
        case .running:
            config.activityType = .running
            config.locationType = .outdoor
        case .strength:
            config.activityType = .traditionalStrengthTraining
            config.locationType = .indoor
        case .walking:
            config.activityType = .walking
            config.locationType = .outdoor
        case .cycling:
            config.activityType = .cycling
            config.locationType = .outdoor
        case .cardio:
            config.activityType = .mixedCardio
            config.locationType = .indoor
        case .other:
            config.activityType = .other
            config.locationType = .unknown
        }
        return config
    }

    private func ingestSample(_ sample: HeartRateSample) {
        currentBPM = Int(sample.bpm.rounded())
        let event = alertEngine.ingest(sample)
        currentZone = alertEngine.currentZone
        if settings.selectedWorkoutKind == .strength {
            // In strength mode, skip high-HR "slow down" alarms during sets and gently confirm Zone 2 recovery between sets.
            if case .recovered = event {
                alertPlayer.play(event: event, settings: settings)
            }
        } else {
            alertPlayer.play(event: event, settings: settings)
        }
    }

    private func applySyncedSettings(_ newSettings: Z2Settings) {
        settings = newSettings
        alertEngine.updatePolicy(AlertPolicy(settings: newSettings))
        if let data = try? JSONEncoder().encode(newSettings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !self.isPaused else { return }
                self.elapsedSeconds += 1
            }
        }
    }
}

extension WatchWorkoutStore: HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState, from fromState: HKWorkoutSessionState, date: Date) {}

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor in
            self.timer?.invalidate(); self.timer = nil
            self.isRunning = false; self.isPaused = false
            self.alertPlayer.deactivateAudio()
        }
    }

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let hrType = HKQuantityType(.heartRate)
        if collectedTypes.contains(hrType),
           let stats = workoutBuilder.statistics(for: hrType),
           let qty = stats.mostRecentQuantity() {
            let bpm = qty.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
            let date = stats.mostRecentQuantityDateInterval()?.end ?? Date()
            Task { @MainActor in self.ingestSample(HeartRateSample(date: date, bpm: bpm)) }
        }

        let energyType = HKQuantityType(.activeEnergyBurned)
        if collectedTypes.contains(energyType),
           let stats = workoutBuilder.statistics(for: energyType),
           let sum = stats.sumQuantity() {
            let kcal = Int(sum.doubleValue(for: .kilocalorie()).rounded())
            Task { @MainActor in self.activeCalories = kcal }
        }
    }

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}

extension WatchWorkoutStore: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if let synced = Z2Settings.from(dictionary: session.receivedApplicationContext) {
            Task { @MainActor in self.applySyncedSettings(synced) }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        if let synced = Z2Settings.from(dictionary: applicationContext) {
            Task { @MainActor in self.applySyncedSettings(synced) }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        if let synced = Z2Settings.from(dictionary: message) {
            Task { @MainActor in self.applySyncedSettings(synced) }
        }
    }
}
