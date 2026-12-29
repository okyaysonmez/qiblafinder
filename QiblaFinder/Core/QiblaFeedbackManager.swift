import Foundation
import AVFoundation
import CoreHaptics
import UIKit

/// Handles haptic vibration and "Allahu Ekber" audio playback when the user aligns with Qibla.
@MainActor
final class QiblaFeedbackManager: NSObject, ObservableObject {
    private var hapticEngine: CHHapticEngine?
    private var audioPlayer: AVAudioPlayer?
    private let speechSynthesizer = AVSpeechSynthesizer()

    /// Tracks whether we are currently inside the aligned zone to avoid repeated triggers.
    private var wasAligned = false
    private var lastTriggerDate: Date = .distantPast

    override init() {
        super.init()
        prepareHaptics()
        configureAudioSession()
    }

    /// Evaluates alignment state transitions and fires haptic + audio feedback on entering 0° Qibla.
    func handleAlignmentState(
        isAligned: Bool,
        soundEnabled: Bool,
        hapticsEnabled: Bool
    ) {
        if isAligned && !wasAligned {
            let now = Date()
            if now.timeIntervalSince(lastTriggerDate) > 2.5 {
                lastTriggerDate = now
                if hapticsEnabled {
                    triggerAlignmentHaptic()
                }
                if soundEnabled {
                    playAllahuAkbar()
                }
            }
        }
        wasAligned = isAligned
    }

    /// Resets alignment latch (e.g., when user taps re-test or switches tabs).
    func resetLatch() {
        wasAligned = false
    }

    /// Triggers a distinct, reassuring haptic pulse using CoreHaptics with UIKit fallback.
    func triggerAlignmentHaptic() {
        let fallbackGenerator = UINotificationFeedbackGenerator()
        fallbackGenerator.prepare()

        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = hapticEngine else {
            fallbackGenerator.notificationOccurred(.success)
            return
        }

        do {
            try engine.start()
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
            let pulse1 = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [intensity, sharpness],
                relativeTime: 0
            )
            let pulse2 = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4)
                ],
                relativeTime: 0.12,
                duration: 0.25
            )
            let pattern = try CHHapticPattern(events: [pulse1, pulse2], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            fallbackGenerator.notificationOccurred(.success)
        }
    }

    /// Plays bundled "allahu_akbar" audio if present, or speaks "الله أكبر" natively via AVSpeechSynthesizer.
    func playAllahuAkbar() {
        configureAudioSession()

        for ext in ["m4a", "mp3", "wav", "caf"] {
            if let url = Bundle.main.url(forResource: "allahu_akbar", withExtension: ext) {
                do {
                    audioPlayer = try AVAudioPlayer(contentsOf: url)
                    audioPlayer?.prepareToPlay()
                    audioPlayer?.play()
                    return
                } catch {
                    // Fall through to AVSpeechSynthesizer
                }
            }
        }

        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: "اللهُ أَكْبَر")
        utterance.voice = AVSpeechSynthesisVoice(language: "ar-SA")
            ?? AVSpeechSynthesisVoice(language: "ar-001")
        utterance.rate = 0.42
        utterance.pitchMultiplier = 0.95
        utterance.volume = 1.0
        speechSynthesizer.speak(utterance)
    }

    private func prepareHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            hapticEngine = try CHHapticEngine()
            hapticEngine?.resetHandler = { [weak self] in
                try? self?.hapticEngine?.start()
            }
            try hapticEngine?.start()
        } catch {
            hapticEngine = nil
        }
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.duckOthers])
            try session.setActive(true)
        } catch {
            // Audio session configuration failure is non-fatal.
        }
    }
}
