import AVFoundation

/// Plays the bundled clip for a letter or word, alternating between the two recorded voices.
/// When no clip is bundled it falls back to the system speech synthesizer, which only speaks
/// Georgian if the device has a Georgian voice.
final class Speaker {
    static let shared = Speaker()
    static let voices = ["eka", "giorgi"]

    private let synthesizer = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?
    private var turn = 0
    private var sessionReady = false

    /// Must match scripts/generate_audio.py: <voice>_<code points in hex joined by "-">.
    static func clipName(voice: String, text: String) -> String {
        voice + "_" + text.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: "-")
    }

    private var systemVoice: AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice.speechVoices().first { $0.language.hasPrefix("ka") }
    }

    var hasClips: Bool {
        !(Bundle.main.urls(forResourcesWithExtension: "mp3", subdirectory: nil) ?? []).isEmpty
    }

    var canSpeak: Bool { hasClips || systemVoice != nil }

    var sourceDescription: String {
        if hasClips { return "Speech: generated clips are bundled (two voices)." }
        if systemVoice != nil { return "Speech: no clips bundled; using the device's Georgian voice." }
        return "Speech: no clips bundled and no Georgian voice on this device, so the speaker buttons are silent."
    }

    private func clip(for text: String) -> URL? {
        let order = turn % 2 == 0 ? Self.voices : Array(Self.voices.reversed())
        for voice in order {
            if let url = Bundle.main.url(forResource: Self.clipName(voice: voice, text: text), withExtension: "mp3") {
                return url
            }
        }
        return nil
    }

    func say(_ text: String) {
        turn += 1
        if let url = clip(for: text), let next = try? AVAudioPlayer(contentsOf: url) {
            // A reading lesson should be audible even with the ringer switched off. Set every time,
            // because recording a take switches the session to another category.
            let session = AVAudioSession.sharedInstance()
            if !sessionReady || session.category != .playback {
                try? session.setCategory(.playback, options: [.mixWithOthers])
                try? session.setActive(true)
                sessionReady = true
            }
            player?.stop()
            player = next
            next.play()
            return
        }
        guard let systemVoice else { return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = systemVoice
        utterance.rate = 0.4
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer.speak(utterance)
    }
}
