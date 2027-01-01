import Foundation

/// Tanaka Max HR + Karvonen 70% HRR Zone 2 ceiling, 5-zone ranges & classifier.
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

    public static func zoneStep(ceilingBPM: Int, restingHR: Double = 60.0) -> Double {
        let rhr = max(40.0, min(95.0, restingHR))
        return max(10.0, (Double(ceilingBPM) - rhr) / 7.0)
    }

    /// Returns the inclusive BPM band for Zone 2 (e.g., 139...152).
    public static func zone2Range(ceilingBPM: Int, restingHR: Double = 60.0) -> ClosedRange<Int> {
        let step = zoneStep(ceilingBPM: ceilingBPM, restingHR: restingHR)
        let lower = max(80, min(ceilingBPM - 8, Int((Double(ceilingBPM) - step).rounded())))
        return lower...ceilingBPM
    }

    /// Human-readable BPM range string for any of the 5 zones (e.g., "≤138", "139–152", "179+").
    public static func bpmRangeLabel(for zone: HeartRateZone, ceilingBPM: Int, restingHR: Double = 60.0) -> String {
        let step = zoneStep(ceilingBPM: ceilingBPM, restingHR: restingHR)
        let z2 = zone2Range(ceilingBPM: ceilingBPM, restingHR: restingHR)
        let z3Upper = Int((Double(ceilingBPM) + step).rounded())
        let z4Upper = Int((Double(ceilingBPM) + 2.0 * step).rounded())

        switch zone {
        case .zone1: return "≤ \(z2.lowerBound - 1)"
        case .zone2: return "\(z2.lowerBound)–\(z2.upperBound)"
        case .zone3: return "\(z2.upperBound + 1)–\(z3Upper)"
        case .zone4: return "\(z3Upper + 1)–\(z4Upper)"
        case .zone5: return "\(z4Upper + 1)+"
        }
    }

    public static func classify(bpm: Double, ceilingBPM: Int, restingHR: Double = 60.0) -> HeartRateZone {
        let step = zoneStep(ceilingBPM: ceilingBPM, restingHR: restingHR)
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
