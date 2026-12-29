import Foundation

/// Tanaka Max HR + Karvonen 70% HRR Zone 2 ceiling & 5-zone classifier.
public enum ZoneCalculator {
    public struct AgePreset: Identifiable, Equatable, Sendable {
        public let id: Int
        public let representativeAge: Int
        public let ceilingBPM: Int
    }

    public static let agePresets: [AgePreset] = [
        AgePreset(id: 0, representativeAge: 25, ceilingBPM: 152),
        AgePreset(id: 1, representativeAge: 35, ceilingBPM: 147),
        AgePreset(id: 2, representativeAge: 45, ceilingBPM: 143),
        AgePreset(id: 3, representativeAge: 55, ceilingBPM: 138)
    ]

    public static func estimatedMaxHR(age: Int) -> Double {
        208.0 - 0.7 * Double(max(15, min(90, age)))
    }

    public static func ceilingBPM(age: Int, restingHR: Double = 60.0) -> Int {
        let maxHR = estimatedMaxHR(age: age)
        let rhr = max(40.0, min(95.0, restingHR))
        let reserve = max(40.0, maxHR - rhr)
        return Z2Settings.clampCeiling(Int((rhr + 0.70 * reserve).rounded()))
    }

    public static func classify(bpm: Double, ceilingBPM: Int, restingHR: Double = 60.0) -> HeartRateZone {
        let step = max(10.0, (Double(ceilingBPM) - restingHR) / 7.0)
        let z2Upper = Double(ceilingBPM)
        switch bpm {
        case ..<(z2Upper - step):          return .zone1
        case ...z2Upper:                   return .zone2
        case ...(z2Upper + step):          return .zone3
        case ...(z2Upper + 2.0 * step):    return .zone4
        default:                           return .zone5
        }
    }
}
