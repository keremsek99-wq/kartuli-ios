import AVFoundation

/// Stand-in for recorded audio. iOS only speaks Georgian if the device has a Georgian voice;
/// when it has none this stays silent, and the screens fall back to the Latin hint.
final class Speaker {
    static let shared = Speaker()

    private let synthesizer = AVSpeechSynthesizer()

    private var voice: AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice.speechVoices().first { $0.language.hasPrefix("ka") }
    }

    var canSpeak: Bool { voice != nil }

    func say(_ text: String) {
        guard let voice else { return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = 0.4
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer.speak(utterance)
    }
}
