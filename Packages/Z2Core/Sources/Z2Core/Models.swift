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
    }

    public var ceilingBPM: Int
    public var autoCalculatedCeilingBPM: Int
    public var ceilingSource: CeilingSource
    public var agePresetIndex: Int?
    public var hapticStrength: HapticStrength
    public var voiceCuesEnabled: Bool
    public var repeatInterval: RepeatIntervalOption
    /// Discards Watch workout after run so Apple Health has zero duplicates when running alongside iPhone NRC.
    public var alertOnlyMode: Bool
    public var weeklyGoalMinutes: Int

    public init(
        ceilingBPM: Int = Bounds.defaultCeilingBPM,
        autoCalculatedCeilingBPM: Int = Bounds.defaultCeilingBPM,
        ceilingSource: CeilingSource = .autoHealth,
        agePresetIndex: Int? = nil,
        hapticStrength: HapticStrength = .medium,
        voiceCuesEnabled: Bool = true,
        repeatInterval: RepeatIntervalOption = .sec20,
        alertOnlyMode: Bool = false,
        weeklyGoalMinutes: Int = Bounds.defaultWeeklyGoalMinutes
    ) {
        self.ceilingBPM = Self.clampCeiling(ceilingBPM)
        self.autoCalculatedCeilingBPM = Self.clampCeiling(autoCalculatedCeilingBPM)
        self.ceilingSource = ceilingSource
        self.agePresetIndex = agePresetIndex
        self.hapticStrength = hapticStrength
        self.voiceCuesEnabled = voiceCuesEnabled
        self.repeatInterval = repeatInterval
        self.alertOnlyMode = alertOnlyMode
        self.weeklyGoalMinutes = Self.clampWeeklyGoal(weeklyGoalMinutes)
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
            "ceilingSource": ceilingSource.rawValue,
            "hapticStrength": hapticStrength.rawValue,
            "voiceCuesEnabled": voiceCuesEnabled,
            "repeatInterval": repeatInterval.rawValue,
            "alertOnlyMode": alertOnlyMode,
            "weeklyGoalMinutes": weeklyGoalMinutes
        ]
        if let idx = agePresetIndex { dict["agePresetIndex"] = idx }
        return dict
    }

    public static func from(dictionary: [String: Any]) -> Z2Settings? {
        guard let ceiling = dictionary["ceilingBPM"] as? Int else { return nil }
        return Z2Settings(
            ceilingBPM: ceiling,
            autoCalculatedCeilingBPM: (dictionary["autoCalculatedCeilingBPM"] as? Int) ?? ceiling,
            ceilingSource: (dictionary["ceilingSource"] as? String).flatMap(CeilingSource.init) ?? .autoHealth,
            agePresetIndex: dictionary["agePresetIndex"] as? Int,
            hapticStrength: (dictionary["hapticStrength"] as? String).flatMap(HapticStrength.init) ?? .medium,
            voiceCuesEnabled: (dictionary["voiceCuesEnabled"] as? Bool) ?? true,
            repeatInterval: (dictionary["repeatInterval"] as? Int).flatMap(RepeatIntervalOption.init) ?? .sec20,
            alertOnlyMode: (dictionary["alertOnlyMode"] as? Bool) ?? false,
            weeklyGoalMinutes: (dictionary["weeklyGoalMinutes"] as? Int) ?? Bounds.defaultWeeklyGoalMinutes
        )
    }
}
