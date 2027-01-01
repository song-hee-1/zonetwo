import Foundation

public struct WorkoutZoneSummary: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let startDate: Date
    public let durationSeconds: TimeInterval
    public let distanceMeters: Double
    public let activeCalories: Double
    public let workoutKind: WorkoutKind
    public let averageBPM: Double
    public let maxBPM: Double
    public let zoneSeconds: [TimeInterval]

    public init(
        id: UUID,
        startDate: Date,
        durationSeconds: TimeInterval,
        distanceMeters: Double,
        activeCalories: Double = 0,
        workoutKind: WorkoutKind = .running,
        averageBPM: Double,
        maxBPM: Double,
        zoneSeconds: [TimeInterval]
    ) {
        self.id = id
        self.startDate = startDate
        self.durationSeconds = max(0, durationSeconds)
        self.distanceMeters = max(0, distanceMeters)
        self.activeCalories = max(0, activeCalories)
        self.workoutKind = workoutKind
        self.averageBPM = max(0, averageBPM)
        self.maxBPM = max(0, maxBPM)
        self.zoneSeconds = zoneSeconds.count == 5 ? zoneSeconds : Array(repeating: 0, count: 5)
    }

    private enum CodingKeys: String, CodingKey {
        case id, startDate, durationSeconds, distanceMeters, activeCalories, workoutKind, averageBPM, maxBPM, zoneSeconds
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(UUID.self, forKey: .id)
        self.startDate = try c.decode(Date.self, forKey: .startDate)
        self.durationSeconds = max(0, try c.decode(TimeInterval.self, forKey: .durationSeconds))
        self.distanceMeters = max(0, try c.decode(Double.self, forKey: .distanceMeters))
        self.activeCalories = max(0, try c.decodeIfPresent(Double.self, forKey: .activeCalories) ?? 0)
        self.workoutKind = try c.decodeIfPresent(WorkoutKind.self, forKey: .workoutKind) ?? .running
        self.averageBPM = max(0, try c.decode(Double.self, forKey: .averageBPM))
        self.maxBPM = max(0, try c.decode(Double.self, forKey: .maxBPM))
        let zones = try c.decode([TimeInterval].self, forKey: .zoneSeconds)
        self.zoneSeconds = zones.count == 5 ? zones : Array(repeating: 0, count: 5)
    }

    public var totalMeasuredSeconds: TimeInterval { max(1, zoneSeconds.reduce(0, +)) }
    public var zone2Seconds: TimeInterval { seconds(for: .zone2) }
    public var zone2RatioPercent: Int { percentage(for: .zone2) }
    public var outsideZone2Percent: Int { max(0, 100 - zone2RatioPercent) }

    public func seconds(for zone: HeartRateZone) -> TimeInterval { zoneSeconds[zone.rawValue - 1] }

    public func percentage(for zone: HeartRateZone) -> Int {
        Int(((seconds(for: zone) / totalMeasuredSeconds) * 100.0).rounded())
    }
}

public struct PeriodStats: Equatable, Sendable {
    public struct Bucket: Identifiable, Equatable, Sendable {
        public let id: String
        public let label: String
        public let zone2Minutes: Int
        public let isCurrent: Bool
    }

    public let totalZone2Minutes: Int
    public let runCount: Int
    public let averageZone2Percent: Int
    public let buckets: [Bucket]
}

/// Pure functions for 5-zone workout summarization and Week/Month/All aggregation.
public enum WorkoutStats {
    public static func summarize(
        workoutID: UUID,
        startDate: Date,
        endDate: Date,
        distanceMeters: Double,
        activeCalories: Double = 0,
        workoutKind: WorkoutKind = .running,
        samples: [HeartRateSample],
        ceilingBPM: Int,
        restingHR: Double = 60.0
    ) -> WorkoutZoneSummary {
        let sorted = samples.sorted { $0.date < $1.date }
        let duration = max(0, endDate.timeIntervalSince(startDate))
        guard !sorted.isEmpty else {
            return WorkoutZoneSummary(
                id: workoutID, startDate: startDate, durationSeconds: duration,
                distanceMeters: distanceMeters, activeCalories: activeCalories, workoutKind: workoutKind,
                averageBPM: 0, maxBPM: 0, zoneSeconds: Array(repeating: 0, count: 5)
            )
        }

        var buckets = Array(repeating: 0.0, count: 5)
        var weightedSum = 0.0
        var totalWeight = 0.0
        var maxHR = 0.0

        for idx in sorted.indices {
            let cur = sorted[idx]
            let nextDate = idx + 1 < sorted.count ? sorted[idx + 1].date : endDate
            let dt = min(30.0, max(1.0, nextDate.timeIntervalSince(cur.date)))
            let zone = ZoneCalculator.classify(bpm: cur.bpm, ceilingBPM: ceilingBPM, restingHR: restingHR)
            buckets[zone.rawValue - 1] += dt
            weightedSum += cur.bpm * dt
            totalWeight += dt
            maxHR = max(maxHR, cur.bpm)
        }

        return WorkoutZoneSummary(
            id: workoutID,
            startDate: startDate,
            durationSeconds: duration,
            distanceMeters: distanceMeters,
            activeCalories: activeCalories,
            workoutKind: workoutKind,
            averageBPM: totalWeight > 0 ? weightedSum / totalWeight : 0,
            maxBPM: maxHR,
            zoneSeconds: buckets
        )
    }

    public static func aggregate(
        summaries: [WorkoutZoneSummary],
        period: AggregationPeriod,
        now: Date = Date(),
        calendar: Calendar = .current,
        locale: Locale = .current
    ) -> PeriodStats {
        let scoped: [WorkoutZoneSummary]
        switch period {
        case .week:
            let start = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? .distantPast
            scoped = summaries.filter { $0.startDate >= start }
        case .month:
            let start = calendar.dateInterval(of: .month, for: now)?.start ?? .distantPast
            scoped = summaries.filter { $0.startDate >= start }
        case .all:
            scoped = summaries
        }

        let totalMins = Int((scoped.reduce(0.0) { $0 + $1.zone2Seconds } / 60.0).rounded())
        let avgPct = scoped.isEmpty ? 0 : Int((Double(scoped.reduce(0) { $0 + $1.zone2RatioPercent }) / Double(scoped.count)).rounded())
        let buckets = makeBuckets(scoped: scoped, all: summaries, period: period, now: now, calendar: calendar, locale: locale)

        return PeriodStats(totalZone2Minutes: totalMins, runCount: scoped.count, averageZone2Percent: avgPct, buckets: buckets)
    }

    private static func makeBuckets(
        scoped: [WorkoutZoneSummary],
        all: [WorkoutZoneSummary],
        period: AggregationPeriod,
        now: Date,
        calendar: Calendar,
        locale: Locale
    ) -> [PeriodStats.Bucket] {
        let isKo = locale.language.languageCode?.identifier == "ko"
        switch period {
        case .week:
            let symbols = calendar.veryShortWeekdaySymbols
            let monFirst = Array(symbols[1...6]) + [symbols[0]]
            let todayIdx = (calendar.component(.weekday, from: now) + 5) % 7
            return (0..<7).map { i in
                let secs = scoped.filter { (calendar.component(.weekday, from: $0.startDate) + 5) % 7 == i }.reduce(0.0) { $0 + $1.zone2Seconds }
                return PeriodStats.Bucket(id: "w-\(i)", label: monFirst[i], zone2Minutes: Int((secs / 60.0).rounded()), isCurrent: i == todayIdx)
            }
        case .month:
            let curWeek = min(4, calendar.component(.weekOfMonth, from: now))
            return (1...4).map { w in
                let secs = scoped.filter { min(4, calendar.component(.weekOfMonth, from: $0.startDate)) == w }.reduce(0.0) { $0 + $1.zone2Seconds }
                return PeriodStats.Bucket(id: "m-\(w)", label: isKo ? "\(w)주" : "W\(w)", zone2Minutes: Int((secs / 60.0).rounded()), isCurrent: w == curWeek)
            }
        case .all:
            let fmt = DateFormatter()
            fmt.locale = locale
            fmt.dateFormat = isKo ? "M월" : "MMM"
            return (0..<6).reversed().compactMap { offset in
                guard let mDate = calendar.date(byAdding: .month, value: -offset, to: now),
                      let interval = calendar.dateInterval(of: .month, for: mDate) else { return nil }
                let secs = all.filter { interval.contains($0.startDate) }.reduce(0.0) { $0 + $1.zone2Seconds }
                return PeriodStats.Bucket(id: "a-\(offset)", label: fmt.string(from: mDate), zone2Minutes: Int((secs / 60.0).rounded()), isCurrent: offset == 0)
            }
        }
    }
}

/// Lightweight local JSON cache keyed by HKWorkout UUID.
public final class ZoneSummaryCache {
    private let fileURL: URL
    private var entries: [UUID: WorkoutZoneSummary] = [:]

    public init(directoryURL: URL? = nil, fileName: String = "z2tap_summaries_v2.json") {
        let dir = directoryURL ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        self.fileURL = dir.appendingPathComponent(fileName)
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([WorkoutZoneSummary].self, from: data) {
            entries = Dictionary(uniqueKeysWithValues: decoded.map { ($0.id, $0) })
        }
    }

    public func get(_ id: UUID) -> WorkoutZoneSummary? { entries[id] }
    public func all() -> [WorkoutZoneSummary] { entries.values.sorted { $0.startDate > $1.startDate } }

    public func set(_ summary: WorkoutZoneSummary) {
        entries[summary.id] = summary
        if let data = try? JSONEncoder().encode(Array(entries.values)) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    public func clear() {
        entries.removeAll()
        try? FileManager.default.removeItem(at: fileURL)
    }
}
