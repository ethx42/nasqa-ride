@preconcurrency import AVFoundation
import CoreLocation

@Observable
class VoiceNavigationService: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()

    var isSpeaking: Bool = false
    var isVoiceEnabled: Bool = true
    private var hasGivenPreparatoryPrompt: Bool = false

    override init() {
        super.init()
        synthesizer.delegate = self
        synthesizer.usesApplicationAudioSession = false
    }

    // MARK: - Speech

    func speak(_ text: String) {
        guard isVoiceEnabled, !text.isEmpty else { return }

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(
            language: Locale.current.language.languageCode?.identifier ?? "en"
        )
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.volume = 1.0
        utterance.pitchMultiplier = 1.0

        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    // MARK: - Prompt State

    func resetPromptState() {
        hasGivenPreparatoryPrompt = false
    }

    // MARK: - Voice Prompt Timing

    /// Determines whether a voice prompt should be spoken based on distance and speed.
    /// Returns the prompt text if it should be spoken now, or nil if no prompt is needed.
    func voicePromptForStep(
        instruction: String,
        distanceToManeuver: CLLocationDistance,
        currentSpeed: CLLocationDistance
    ) -> String? {
        let preparatoryDistance = max(200, min(1000, currentSpeed * 15))
        let finalDistance = max(50, min(300, currentSpeed * 5))

        if distanceToManeuver <= finalDistance {
            return instruction
        }

        if distanceToManeuver <= preparatoryDistance, !hasGivenPreparatoryPrompt {
            hasGivenPreparatoryPrompt = true
            return "In \(Int(distanceToManeuver)) meters, \(instruction.lowercased())"
        }

        return nil
    }

    // MARK: - AVSpeechSynthesizerDelegate

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        isSpeaking = true
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        isSpeaking = false
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        isSpeaking = false
    }
}
