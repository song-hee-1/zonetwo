import Foundation
import HealthKit
import WorkoutKit
import Z2Core

/// Builds native Apple WorkoutKit plans with custom Zone 2 HeartRateRangeAlert
/// so users can run workouts inside Apple's built-in Watch Workout app with their exact ZoneTwo BPM band.
enum AppleWorkoutBridge {
    static func hkActivity(for kind: WorkoutKind) -> (HKWorkoutActivityType, HKWorkoutSessionLocationType) {
        switch kind {
        case .running:  return (.running, .outdoor)
        case .walking:  return (.walking, .outdoor)
        case .cycling:  return (.cycling, .outdoor)
        case .cardio:   return (.mixedCardio, .indoor)
        case .strength: return (.traditionalStrengthTraining, .indoor)
        case .other:    return (.other, .unknown)
        }
    }

    static func makePlan(kind: WorkoutKind, range: ClosedRange<Int>) -> WorkoutPlan? {
        let (activity, location) = hkActivity(for: kind)
        guard CustomWorkout.supportsActivity(activity) else { return nil }

        let alert = HeartRateRangeAlert.heartRate(Double(range.lowerBound)...Double(range.upperBound))
        let supportsHR = CustomWorkout.supportsAlert(alert, activity: activity, location: location)
        let step = IntervalStep(.work, goal: .open, alert: supportsHR ? alert : nil)
        let title = "ZoneTwo \(range.lowerBound)–\(range.upperBound) BPM"
        let custom = CustomWorkout(
            activity: activity,
            location: location,
            displayName: title,
            blocks: [IntervalBlock(steps: [step], iterations: 1)]
        )
        return WorkoutPlan(.custom(custom))
    }

    static func fallbackPlan(range: ClosedRange<Int>) -> WorkoutPlan {
        let alert = HeartRateRangeAlert.heartRate(Double(range.lowerBound)...Double(range.upperBound))
        let step = IntervalStep(.work, goal: .open, alert: alert)
        let custom = CustomWorkout(
            activity: .running,
            location: .outdoor,
            displayName: "ZoneTwo \(range.lowerBound)–\(range.upperBound) BPM",
            blocks: [IntervalBlock(steps: [step], iterations: 1)]
        )
        return WorkoutPlan(.custom(custom))
    }

    static func supportedKindsWithHRAlert(range: ClosedRange<Int>) -> [WorkoutKind] {
        let alert = HeartRateRangeAlert.heartRate(Double(range.lowerBound)...Double(range.upperBound))
        return WorkoutKind.watchSelectable.filter { kind in
            let (activity, location) = hkActivity(for: kind)
            return CustomWorkout.supportsActivity(activity)
                && CustomWorkout.supportsAlert(alert, activity: activity, location: location)
        }
    }
}
