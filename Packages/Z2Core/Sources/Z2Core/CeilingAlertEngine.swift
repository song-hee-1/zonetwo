import Foundation

public enum AlertEvent: Equatable, Sendable {
    case none
    case exceeded(zone: HeartRateZone, isRepeat: Bool)
    case recovered(zone: HeartRateZone)
}

public struct AlertPolicy: Equatable, Sendable {
    public var ceilingBPM: Int
    public var restingHR: Double
    public var breachHoldSeconds: TimeInterval
    public var recoveryHoldSeconds: TimeInterval
    public var hysteresisBPM: Double
    public var repeatIntervalSeconds: TimeInterval?
    public var emaTimeConstantSeconds: TimeInterval

    public init(
        ceilingBPM: Int = Z2Settings.Bounds.defaultCeilingBPM,
        restingHR: Double = 60.0,
        breachHoldSeconds: TimeInterval = 10.0,
        recoveryHoldSeconds: TimeInterval = 5.0,
        hysteresisBPM: Double = 3.0,
        repeatIntervalSeconds: TimeInterval? = 20.0,
        emaTimeConstantSeconds: TimeInterval = 5.0
    ) {
        self.ceilingBPM = Z2Settings.clampCeiling(ceilingBPM)
        self.restingHR = restingHR
        self.breachHoldSeconds = max(0, breachHoldSeconds)
        self.recoveryHoldSeconds = max(0, recoveryHoldSeconds)
        self.hysteresisBPM = max(0, hysteresisBPM)
        self.repeatIntervalSeconds = repeatIntervalSeconds
        self.emaTimeConstantSeconds = max(0.1, emaTimeConstantSeconds)
    }

    public init(settings: Z2Settings, restingHR: Double = 60.0) {
        self.init(
            ceilingBPM: settings.ceilingBPM,
            restingHR: restingHR,
            repeatIntervalSeconds: settings.repeatInterval.timeInterval
        )
    }
}

/// Real-time single-ceiling heart rate state machine.
/// 5s EMA smoothing + 10s breach hold + 3 BPM hysteresis + zero low-HR nagging.
public final class CeilingAlertEngine: @unchecked Sendable {
    public enum State: Equatable, Sendable { case underCeiling, overCeiling }

    public private(set) var policy: AlertPolicy
    public private(set) var state: State = .underCeiling
    public private(set) var smoothedBPM: Double?
    public private(set) var currentZone: HeartRateZone = .zone2

    private var lastSampleDate: Date?
    private var breachStartedAt: Date?
    private var recoveryStartedAt: Date?
    private var lastAlertDate: Date?

    public init(policy: AlertPolicy = AlertPolicy()) {
        self.policy = policy
    }

    public func updatePolicy(_ newPolicy: AlertPolicy) {
        self.policy = newPolicy
    }

    public func reset() {
        state = .underCeiling
        smoothedBPM = nil
        currentZone = .zone2
        lastSampleDate = nil
        breachStartedAt = nil
        recoveryStartedAt = nil
        lastAlertDate = nil
    }

    public func ingest(_ sample: HeartRateSample) -> AlertEvent {
        let filtered = applyEMA(sample)
        currentZone = ZoneCalculator.classify(bpm: filtered, ceilingBPM: policy.ceilingBPM, restingHR: policy.restingHR)

        switch state {
        case .underCeiling: return handleUnderCeiling(bpm: filtered, at: sample.date)
        case .overCeiling:  return handleOverCeiling(bpm: filtered, at: sample.date)
        }
    }

    private func handleUnderCeiling(bpm: Double, at date: Date) -> AlertEvent {
        recoveryStartedAt = nil
        guard bpm > Double(policy.ceilingBPM) else {
            breachStartedAt = nil
            return .none
        }
        let start = breachStartedAt ?? { breachStartedAt = date; return date }()
        guard date.timeIntervalSince(start) >= policy.breachHoldSeconds else { return .none }

        state = .overCeiling
        breachStartedAt = nil
        lastAlertDate = date
        return .exceeded(zone: currentZone.isAboveTargetCeiling ? currentZone : .zone3, isRepeat: false)
    }

    private func handleOverCeiling(bpm: Double, at date: Date) -> AlertEvent {
        breachStartedAt = nil
        if bpm <= Double(policy.ceilingBPM) - policy.hysteresisBPM {
            let start = recoveryStartedAt ?? { recoveryStartedAt = date; return date }()
            guard date.timeIntervalSince(start) >= policy.recoveryHoldSeconds else { return .none }
            state = .underCeiling
            recoveryStartedAt = nil
            lastAlertDate = nil
            return .recovered(zone: currentZone.isAboveTargetCeiling ? .zone2 : currentZone)
        }

        recoveryStartedAt = nil
        if let repeatSec = policy.repeatIntervalSeconds,
           repeatSec > 0,
           let last = lastAlertDate,
           date.timeIntervalSince(last) >= repeatSec {
            lastAlertDate = date
            return .exceeded(zone: currentZone.isAboveTargetCeiling ? currentZone : .zone3, isRepeat: true)
        }
        return .none
    }

    private func applyEMA(_ sample: HeartRateSample) -> Double {
        guard let prev = smoothedBPM, let prevDate = lastSampleDate else {
            smoothedBPM = sample.bpm
            lastSampleDate = sample.date
            return sample.bpm
        }
        let dt = max(0, sample.date.timeIntervalSince(prevDate))
        lastSampleDate = sample.date
        let alpha = dt > 0 ? 1.0 - exp(-dt / policy.emaTimeConstantSeconds) : 1.0
        let next = prev + alpha * (sample.bpm - prev)
        smoothedBPM = next
        return next
    }
}
