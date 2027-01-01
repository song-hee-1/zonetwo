import XCTest
@testable import Z2Core

final class Z2CoreTests: XCTestCase {
    func testKarvonenZone2Ceilings() {
        XCTAssertEqual(ZoneCalculator.ceilingBPM(age: 25, restingHR: 60), 151)
        XCTAssertEqual(ZoneCalculator.ceilingBPM(age: 35, restingHR: 60), 146)
        XCTAssertEqual(ZoneCalculator.ceilingBPM(age: 45, restingHR: 62), 142)
        XCTAssertEqual(ZoneCalculator.ceilingBPM(age: 55, restingHR: 64), 138)
    }

    func testZone2RangeAndFiveZoneLabels() {
        let range = ZoneCalculator.zone2Range(ceilingBPM: 152, restingHR: 60)
        XCTAssertEqual(range, 139...152)
        XCTAssertEqual(ZoneCalculator.bpmRangeLabel(for: .zone1, ceilingBPM: 152, restingHR: 60), "≤ 138")
        XCTAssertEqual(ZoneCalculator.bpmRangeLabel(for: .zone2, ceilingBPM: 152, restingHR: 60), "139–152")
        XCTAssertEqual(ZoneCalculator.bpmRangeLabel(for: .zone3, ceilingBPM: 152, restingHR: 60), "153–165")
        XCTAssertEqual(ZoneCalculator.bpmRangeLabel(for: .zone4, ceilingBPM: 152, restingHR: 60), "166–178")
        XCTAssertEqual(ZoneCalculator.bpmRangeLabel(for: .zone5, ceilingBPM: 152, restingHR: 60), "179+")
    }

    func testCeilingAlertEngineHysteresisAndEscalation() {
        let engine = CeilingAlertEngine(policy: .init(
            ceilingBPM: 147, breachHoldSeconds: 10, recoveryHoldSeconds: 5,
            hysteresisBPM: 3, repeatIntervalSeconds: 20, emaTimeConstantSeconds: 0.5
        ))
        let t0 = Date(timeIntervalSince1970: 2_000)
        XCTAssertEqual(engine.ingest(.init(date: t0, bpm: 154)), .none)
        XCTAssertEqual(engine.ingest(.init(date: t0.addingTimeInterval(10), bpm: 154)), .exceeded(zone: .zone3, isRepeat: false))
        XCTAssertEqual(engine.ingest(.init(date: t0.addingTimeInterval(18), bpm: 146)), .none)
        XCTAssertEqual(engine.ingest(.init(date: t0.addingTimeInterval(30), bpm: 168)), .exceeded(zone: .zone4, isRepeat: true))
        XCTAssertEqual(engine.ingest(.init(date: t0.addingTimeInterval(35), bpm: 140)), .none)
        XCTAssertEqual(engine.ingest(.init(date: t0.addingTimeInterval(40), bpm: 140)), .recovered(zone: .zone2))
    }

    func testSettingsDictionaryRoundTrip() {
        let s = Z2Settings(
            ceilingBPM: 151,
            restingHR: 58,
            ceilingSource: .manual,
            hapticStrength: .strong,
            voiceCuesEnabled: false,
            repeatInterval: .sec30,
            alertOnlyMode: true,
            weeklyGoalMinutes: 180,
            selectedWorkoutKind: .strength
        )
        XCTAssertEqual(Z2Settings.from(dictionary: s.toDictionary()), s)
    }

    func testWorkoutKindCycling() {
        XCTAssertEqual(WorkoutKind.running.nextWatchSelectable(), .strength)
        XCTAssertEqual(WorkoutKind.strength.nextWatchSelectable(), .walking)
        XCTAssertEqual(WorkoutKind.cycling.nextWatchSelectable(), .running)
        XCTAssertFalse(WorkoutKind.strength.usesDistance)
        XCTAssertTrue(WorkoutKind.running.usesDistance)
    }
}
