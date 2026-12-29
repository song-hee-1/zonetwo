import Foundation
import Z2Core

@main
struct Z2CoreVerify {
    static func main() {
        var passed = 0
        var failed = 0

        func assertEq<T: Equatable>(_ name: String, _ actual: T, _ expected: T) {
            if actual == expected {
                passed += 1
                print("PASS | \(name)")
            } else {
                failed += 1
                print("FAIL | \(name) — expected \(expected), got \(actual)")
            }
        }

        // 1. ZoneCalculator
        assertEq("Karvonen age 25 RHR 60", ZoneCalculator.ceilingBPM(age: 25, restingHR: 60), 151)
        assertEq("Karvonen age 35 RHR 60", ZoneCalculator.ceilingBPM(age: 35, restingHR: 60), 146)
        assertEq("Karvonen age 45 RHR 62", ZoneCalculator.ceilingBPM(age: 45, restingHR: 62), 142)
        assertEq("Karvonen age 55 RHR 64", ZoneCalculator.ceilingBPM(age: 55, restingHR: 64), 138)
        assertEq("Classify Z1", ZoneCalculator.classify(bpm: 120, ceilingBPM: 147), .zone1)
        assertEq("Classify Z2", ZoneCalculator.classify(bpm: 147, ceilingBPM: 147), .zone2)
        assertEq("Classify Z3", ZoneCalculator.classify(bpm: 154, ceilingBPM: 147), .zone3)
        assertEq("Classify Z4", ZoneCalculator.classify(bpm: 166, ceilingBPM: 147), .zone4)
        assertEq("Classify Z5", ZoneCalculator.classify(bpm: 180, ceilingBPM: 147), .zone5)

        // 2. CeilingAlertEngine
        let spikeEngine = CeilingAlertEngine(policy: .init(ceilingBPM: 147, breachHoldSeconds: 10, emaTimeConstantSeconds: 1))
        let t0 = Date(timeIntervalSince1970: 1_000)
        _ = spikeEngine.ingest(.init(date: t0, bpm: 140))
        var spikeFired = false
        for s in 1...8 where spikeEngine.ingest(.init(date: t0.addingTimeInterval(Double(s)), bpm: 155)) != .none {
            spikeFired = true
        }
        assertEq("8s hill spike ignored", spikeFired, false)

        let engine = CeilingAlertEngine(policy: .init(
            ceilingBPM: 147, breachHoldSeconds: 10, recoveryHoldSeconds: 5,
            hysteresisBPM: 3, repeatIntervalSeconds: 20, emaTimeConstantSeconds: 0.5
        ))
        let t1 = Date(timeIntervalSince1970: 2_000)
        _ = engine.ingest(.init(date: t1, bpm: 154))
        assertEq("9s silent", engine.ingest(.init(date: t1.addingTimeInterval(9), bpm: 154)), .none)
        assertEq("10s fires Zone 3", engine.ingest(.init(date: t1.addingTimeInterval(10), bpm: 154)), .exceeded(zone: .zone3, isRepeat: false))
        assertEq("146 BPM stays overCeiling", engine.ingest(.init(date: t1.addingTimeInterval(18), bpm: 146)), .none)
        assertEq("30s escalates Zone 4 repeat", engine.ingest(.init(date: t1.addingTimeInterval(30), bpm: 168)), .exceeded(zone: .zone4, isRepeat: true))
        _ = engine.ingest(.init(date: t1.addingTimeInterval(35), bpm: 140))
        assertEq("5s below 144 recovers", engine.ingest(.init(date: t1.addingTimeInterval(40), bpm: 140)), .recovered(zone: .zone2))

        let lowEngine = CeilingAlertEngine()
        var lowFired = false
        for s in stride(from: 0, through: 300, by: 5) where lowEngine.ingest(.init(date: t1.addingTimeInterval(Double(s)), bpm: 112)) != .none {
            lowFired = true
        }
        assertEq("Low HR never nags", lowFired, false)

        // 3. WorkoutStats & Cache
        let now = Date()
        let start = now.addingTimeInterval(-100)
        let samples = (0..<10).map { HeartRateSample(date: start.addingTimeInterval(Double($0)), bpm: 120) }
            + (10..<90).map { HeartRateSample(date: start.addingTimeInterval(Double($0)), bpm: 140) }
            + (90..<100).map { HeartRateSample(date: start.addingTimeInterval(Double($0)), bpm: 155) }
        let wid = UUID()
        let summary = WorkoutStats.summarize(workoutID: wid, startDate: start, endDate: now, distanceMeters: 5200, samples: samples, ceilingBPM: 147)
        assertEq("Zone 1 = 10%", summary.percentage(for: .zone1), 10)
        assertEq("Zone 2 = 80%", summary.percentage(for: .zone2), 80)
        assertEq("Zone 3 = 10%", summary.percentage(for: .zone3), 10)
        assertEq("Week buckets = 7", WorkoutStats.aggregate(summaries: [summary], period: .week, now: now).buckets.count, 7)
        assertEq("Month buckets = 4", WorkoutStats.aggregate(summaries: [summary], period: .month, now: now).buckets.count, 4)
        assertEq("All buckets = 6", WorkoutStats.aggregate(summaries: [summary], period: .all, now: now).buckets.count, 6)

        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        let c1 = ZoneSummaryCache(directoryURL: tmp)
        c1.set(summary)
        let c2 = ZoneSummaryCache(directoryURL: tmp)
        assertEq("Disk cache round-trip", c2.get(wid), summary)

        // 4. Settings Codec & Clamping
        let cfg = Z2Settings(ceilingBPM: 999, hapticStrength: .strong, voiceCuesEnabled: false, repeatInterval: .sec30, alertOnlyMode: true, weeklyGoalMinutes: 180)
        assertEq("Ceiling clamped to 185", cfg.ceilingBPM, 185)
        assertEq("Settings dict round-trip", Z2Settings.from(dictionary: cfg.toDictionary()), cfg)

        print("\nZ2CORE VERIFY: \(passed)/\(passed + failed) PASSED")
        if failed > 0 { exit(1) }
    }
}
