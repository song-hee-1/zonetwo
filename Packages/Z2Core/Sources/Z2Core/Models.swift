import Foundation

public enum HeartRateZone: Int, CaseIterable, Codable, Sendable, Identifiable {
    case zone1 = 1, zone2, zone3, zone4, zone5

    public var id: Int { rawValue }
    public var displayName: String { "Zone \(rawValue)" }

    public var percentageLabel: String {
        switch self {
        case .zone1: return "50–60%"
        case .zone2: return "60–70%"
        case .zone3: return "70–80%"
        case .zone4: return "80–90%"
        case .zone5: return "90–100%"
        }
    }

    public var isAboveTargetCeiling: Bool { rawValue >= HeartRateZone.zone3.rawValue }
}

public enum WorkoutKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case running
    case strength
    case walking
    case cycling
    case cardio
    case other

    public var id: String { rawValue }

    public static var watchSelectable: [WorkoutKind] {
        [.running, .strength, .walking, .cycling]
    }

    public var sfSymbol: String {
        switch self {
        case .running:  return "figure.run"
        case .strength: return "figure.strengthtraining.traditional"
        case .walking:  return "figure.walk"
        case .cycling:  return "figure.outdoor.cycle"
        case .cardio:   return "figure.mixed.cardio"
        case .other:    return "heart.circle.fill"
        }
    }

    public var usesDistance: Bool {
        switch self {
        case .running, .walking, .cycling: return true
        case .strength, .cardio, .other:   return false
        }
    }

    public func nextWatchSelectable() -> WorkoutKind {
        let list = Self.watchSelectable
        guard let idx = list.firstIndex(of: self) else { return .running }
        return list[(idx + 1) % list.count]
    }
}

public enum HapticStrength: String, CaseIterable, Codable, Sendable {
    case medium, strong, off

    public func next() -> HapticStrength {
        switch self {
        case .medium: return .strong
        case .strong: return .off
        case .off:    return .medium
        }
    }
}

public enum RepeatIntervalOption: Int, CaseIterable, Codable, Sendable {
    case sec15 = 15, sec20 = 20, sec30 = 30, off = 0

    public var timeInterval: TimeInterval? { self == .off ? nil : TimeInterval(rawValue) }

    public func next() -> RepeatIntervalOption {
        switch self {
        case .sec15: return .sec20
        case .sec20: return .sec30
        case .sec30: return .off
        case .off:   return .sec15
        }
    }
}

public enum CeilingSource: String, Codable, Sendable {
    case autoHealth, agePreset, manual
}

public enum AggregationPeriod: String, CaseIterable, Identifiable, Sendable {
    case week, month, all
    public var id: String { rawValue }
}

public struct HeartRateSample: Equatable, Sendable {
    public let date: Date
    public let bpm: Double

    public init(date: Date, bpm: Double) {
        self.date = date
        self.bpm = bpm
    }
}

public struct Z2Settings: Codable, Equatable, Sendable {
    public enum Bounds {
        public static let defaultCeilingBPM = 147
        public static let minCeilingBPM = 110
        public static let maxCeilingBPM = 185
        public static let defaultWeeklyGoalMinutes = 150
        public static let minWeeklyGoalMinutes = 30
        public static let maxWeeklyGoalMinutes = 420
        public static let defaultRestingHR = 60.0
    }

    public var ceilingBPM: Int
    public var autoCalculatedCeilingBPM: Int
    public var restingHR: Double
    public var ceilingSource: CeilingSource
    public var agePresetIndex: Int?
    public var hapticStrength: HapticStrength
    public var voiceCuesEnabled: Bool
    public var repeatInterval: RepeatIntervalOption
    /// Discards Watch workout after session so Apple Health has zero duplicates when using another tracking app.
    public var alertOnlyMode: Bool
    public var weeklyGoalMinutes: Int
    public var selectedWorkoutKind: WorkoutKind

    public init(
        ceilingBPM: Int = Bounds.defaultCeilingBPM,
        autoCalculatedCeilingBPM: Int = Bounds.defaultCeilingBPM,
        restingHR: Double = Bounds.defaultRestingHR,
        ceilingSource: CeilingSource = .autoHealth,
        agePresetIndex: Int? = nil,
        hapticStrength: HapticStrength = .medium,
        voiceCuesEnabled: Bool = true,
        repeatInterval: RepeatIntervalOption = .sec20,
        alertOnlyMode: Bool = false,
        weeklyGoalMinutes: Int = Bounds.defaultWeeklyGoalMinutes,
        selectedWorkoutKind: WorkoutKind = .running
    ) {
        self.ceilingBPM = Self.clampCeiling(ceilingBPM)
        self.autoCalculatedCeilingBPM = Self.clampCeiling(autoCalculatedCeilingBPM)
        self.restingHR = max(40.0, min(95.0, restingHR))
        self.ceilingSource = ceilingSource
        self.agePresetIndex = agePresetIndex
        self.hapticStrength = hapticStrength
        self.voiceCuesEnabled = voiceCuesEnabled
        self.repeatInterval = repeatInterval
        self.alertOnlyMode = alertOnlyMode
        self.weeklyGoalMinutes = Self.clampWeeklyGoal(weeklyGoalMinutes)
        self.selectedWorkoutKind = selectedWorkoutKind
    }

    private enum CodingKeys: String, CodingKey {
        case ceilingBPM, autoCalculatedCeilingBPM, restingHR, ceilingSource, agePresetIndex
        case hapticStrength, voiceCuesEnabled, repeatInterval, alertOnlyMode, weeklyGoalMinutes
        case selectedWorkoutKind
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let ceiling = try c.decodeIfPresent(Int.self, forKey: .ceilingBPM) ?? Bounds.defaultCeilingBPM
        self.ceilingBPM = Self.clampCeiling(ceiling)
        self.autoCalculatedCeilingBPM = Self.clampCeiling(try c.decodeIfPresent(Int.self, forKey: .autoCalculatedCeilingBPM) ?? ceiling)
        self.restingHR = max(40.0, min(95.0, try c.decodeIfPresent(Double.self, forKey: .restingHR) ?? Bounds.defaultRestingHR))
        self.ceilingSource = try c.decodeIfPresent(CeilingSource.self, forKey: .ceilingSource) ?? .autoHealth
        self.agePresetIndex = try c.decodeIfPresent(Int.self, forKey: .agePresetIndex)
        self.hapticStrength = try c.decodeIfPresent(HapticStrength.self, forKey: .hapticStrength) ?? .medium
        self.voiceCuesEnabled = try c.decodeIfPresent(Bool.self, forKey: .voiceCuesEnabled) ?? true
        self.repeatInterval = try c.decodeIfPresent(RepeatIntervalOption.self, forKey: .repeatInterval) ?? .sec20
        self.alertOnlyMode = try c.decodeIfPresent(Bool.self, forKey: .alertOnlyMode) ?? false
        self.weeklyGoalMinutes = Self.clampWeeklyGoal(try c.decodeIfPresent(Int.self, forKey: .weeklyGoalMinutes) ?? Bounds.defaultWeeklyGoalMinutes)
        self.selectedWorkoutKind = try c.decodeIfPresent(WorkoutKind.self, forKey: .selectedWorkoutKind) ?? .running
    }

    public var zone2Range: ClosedRange<Int> {
        ZoneCalculator.zone2Range(ceilingBPM: ceilingBPM, restingHR: restingHR)
    }

    public var zone2RangeLabel: String {
        "\(zone2Range.lowerBound)–\(zone2Range.upperBound)"
    }

    public static func clampCeiling(_ value: Int) -> Int {
        min(Bounds.maxCeilingBPM, max(Bounds.minCeilingBPM, value))
    }

    public static func clampWeeklyGoal(_ value: Int) -> Int {
        min(Bounds.maxWeeklyGoalMinutes, max(Bounds.minWeeklyGoalMinutes, value))
    }

    public func toDictionary() -> [String: Any] {
        var dict: [String: Any] = [
            "ceilingBPM": ceilingBPM,
            "autoCalculatedCeilingBPM": autoCalculatedCeilingBPM,
            "restingHR": restingHR,
            "ceilingSource": ceilingSource.rawValue,
            "hapticStrength": hapticStrength.rawValue,
            "voiceCuesEnabled": voiceCuesEnabled,
            "repeatInterval": repeatInterval.rawValue,
            "alertOnlyMode": alertOnlyMode,
            "weeklyGoalMinutes": weeklyGoalMinutes,
            "selectedWorkoutKind": selectedWorkoutKind.rawValue
        ]
        if let idx = agePresetIndex { dict["agePresetIndex"] = idx }
        return dict
    }

    public static func from(dictionary: [String: Any]) -> Z2Settings? {
        guard let ceiling = dictionary["ceilingBPM"] as? Int else { return nil }
        return Z2Settings(
            ceilingBPM: ceiling,
            autoCalculatedCeilingBPM: (dictionary["autoCalculatedCeilingBPM"] as? Int) ?? ceiling,
            restingHR: (dictionary["restingHR"] as? Double) ?? Bounds.defaultRestingHR,
            ceilingSource: (dictionary["ceilingSource"] as? String).flatMap(CeilingSource.init) ?? .autoHealth,
            agePresetIndex: dictionary["agePresetIndex"] as? Int,
            hapticStrength: (dictionary["hapticStrength"] as? String).flatMap(HapticStrength.init) ?? .medium,
            voiceCuesEnabled: (dictionary["voiceCuesEnabled"] as? Bool) ?? true,
            repeatInterval: (dictionary["repeatInterval"] as? Int).flatMap(RepeatIntervalOption.init) ?? .sec20,
            alertOnlyMode: (dictionary["alertOnlyMode"] as? Bool) ?? false,
            weeklyGoalMinutes: (dictionary["weeklyGoalMinutes"] as? Int) ?? Bounds.defaultWeeklyGoalMinutes,
            selectedWorkoutKind: (dictionary["selectedWorkoutKind"] as? String).flatMap(WorkoutKind.init) ?? .running
        )
    }
}
