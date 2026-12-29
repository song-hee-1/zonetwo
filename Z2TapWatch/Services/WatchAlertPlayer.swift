import Foundation
import WatchKit
import AVFoundation
import Z2Core

/// Handles escalating watchOS haptics + music-ducked voice cues.
@MainActor
final class WatchAlertPlayer {
    private let synthesizer = AVSpeechSynthesizer()

    func prepareAudio() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .voicePrompt, options: [.mixWithOthers, .duckOthers])
    }

    func deactivateAudio() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func play(event: AlertEvent, settings: Z2Settings) {
        switch event {
        case .none:
            return
        case .exceeded(let zone, _):
            playHaptic(for: zone, strength: settings.hapticStrength)
            if settings.voiceCuesEnabled { speak(zone: zone) }
        case .recovered:
            if settings.hapticStrength != .off { WKInterfaceDevice.current().play(.success) }
        }
    }

    private func playHaptic(for zone: HeartRateZone, strength: HapticStrength) {
        guard strength != .off else { return }
        let repeats: Int
        switch zone {
        case .zone3: repeats = strength == .strong ? 3 : 2
        case .zone4: repeats = strength == .strong ? 4 : 3
        case .zone5: repeats = 4
        default:     return
        }
        let type: WKHapticType = zone.rawValue >= 4 ? .failure : .retry
        for idx in 0..<repeats {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * 0.22) {
                WKInterfaceDevice.current().play(type)
            }
        }
    }

    private func speak(zone: HeartRateZone) {
        try? AVAudioSession.sharedInstance().setActive(true)
        let isKo = Locale.current.language.languageCode?.identifier == "ko"
        let utterance = AVSpeechUtterance(string: isKo ? "존 \(zone.rawValue)" : "Zone \(zone.rawValue)")
        utterance.voice = AVSpeechSynthesisVoice(language: isKo ? "ko-KR" : "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer.speak(utterance)

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
            self?.deactivateAudio()
        }
    }
}
