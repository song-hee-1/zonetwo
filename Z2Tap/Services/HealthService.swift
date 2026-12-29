import Foundation
import HealthKit
import Z2Core

/// Isolated Apple HealthKit service (reads profile + running workouts across NRC, Strava, Apple Workout, Z2Tap).
final class HealthService {
    struct Profile { let age: Int; let restingHR: Double }
    private let store = HKHealthStore()

    func requestAuthorization() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else { return false }
        let readTypes: Set<HKObjectType> = [
            HKObjectType.workoutType(),
            HKQuantityType(.heartRate),
            HKQuantityType(.restingHeartRate),
            HKQuantityType(.distanceWalkingRunning),
            HKCharacteristicType(.dateOfBirth)
        ]
        let shareTypes: Set<HKSampleType> = [
            HKObjectType.workoutType(),
            HKQuantityType(.heartRate),
            HKQuantityType(.distanceWalkingRunning)
        ]
        do {
            try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
            return true
        } catch {
            return false
        }
    }

    func fetchProfile() async -> Profile? {
        guard HKHealthStore.isHealthDataAvailable() else { return nil }
        let age: Int
        if let dob = try? store.dateOfBirthComponents(),
           let birth = Calendar.current.date(from: dob),
           let years = Calendar.current.dateComponents([.year], from: birth, to: Date()).year {
            age = years
        } else {
            age = 35
        }
        let rhr = await fetchLatestRestingHR() ?? 60.0
        return Profile(age: age, restingHR: rhr)
    }

    func syncSummaries(cache: ZoneSummaryCache, ceilingBPM: Int, restingHR: Double) async -> [WorkoutZoneSummary] {
        guard HKHealthStore.isHealthDataAvailable() else { return cache.all() }
        let workouts = await fetchRunningWorkouts(limit: 200)
        for workout in workouts where cache.get(workout.uuid) == nil {
            let samples = await fetchHeartRates(from: workout.startDate, to: workout.endDate)
            let summary = WorkoutStats.summarize(
                workoutID: workout.uuid,
                startDate: workout.startDate,
                endDate: workout.endDate,
                distanceMeters: workout.totalDistance?.doubleValue(for: .meter()) ?? 0,
                samples: samples,
                ceilingBPM: ceilingBPM,
                restingHR: restingHR
            )
            cache.set(summary)
        }
        return cache.all()
    }

    private func fetchLatestRestingHR() async -> Double? {
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        return await withCheckedContinuation { cont in
            let q = HKSampleQuery(sampleType: HKQuantityType(.restingHeartRate), predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                guard let s = samples?.first as? HKQuantitySample else { cont.resume(returning: nil); return }
                cont.resume(returning: s.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute())))
            }
            store.execute(q)
        }
    }

    private func fetchRunningWorkouts(limit: Int) async -> [HKWorkout] {
        let predicate = HKQuery.predicateForWorkouts(with: .running)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        return await withCheckedContinuation { cont in
            let q = HKSampleQuery(sampleType: .workoutType(), predicate: predicate, limit: limit, sortDescriptors: [sort]) { _, samples, _ in
                cont.resume(returning: (samples as? [HKWorkout]) ?? [])
            }
            store.execute(q)
        }
    }

    private func fetchHeartRates(from start: Date, to end: Date) async -> [HeartRateSample] {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
        return await withCheckedContinuation { cont in
            let q = HKSampleQuery(sampleType: HKQuantityType(.heartRate), predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, samples, _ in
                let unit = HKUnit.count().unitDivided(by: .minute())
                let mapped = (samples as? [HKQuantitySample] ?? []).map {
                    HeartRateSample(date: $0.startDate, bpm: $0.quantity.doubleValue(for: unit))
                }
                cont.resume(returning: mapped)
            }
            store.execute(q)
        }
    }
}
