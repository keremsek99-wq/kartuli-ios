import AVFoundation

/// Plays the bundled clip for a letter, word or sentence. Words alternate between the two generated
/// voices; letters keep to one.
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
        if hasClips { return "Speech: generated clips are bundled (two voices for words, one for letters)." }
        if systemVoice != nil { return "Speech: no clips bundled; using the device's Georgian voice." }
        return "Speech: no clips bundled and no Georgian voice on this device, so the speaker buttons are silent."
    }

    /// Which voices may play which clip, from scripts/pick_voices.py. A lone letter is tied to one voice
    /// so it always sounds the same; a word one voice gets wrong is tied to the other. Anything not
    /// listed may be played in either voice.
    private lazy var allowed: [String: [String]] = {
        guard let url = Bundle.main.url(forResource: "voices", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let map = try? JSONDecoder().decode([String: [String]].self, from: data) else { return [:] }
        return map
    }()

    private func clip(for text: String) -> URL? {
        let voices = allowed[text] ?? Self.voices
        let order = turn % 2 == 0 ? voices : Array(voices.reversed())
        for voice in order {
            if let url = Bundle.main.url(forResource: Self.clipName(voice: voice, text: text), withExtension: "mp3") {
                return url
            }
        }
        return nil
    }

    /// A reading lesson should be audible even with the ringer switched off. Called before every clip,
    /// because recording a take switches the session to another category.
    func preparePlayback() {
        let session = AVAudioSession.sharedInstance()
        if !sessionReady || session.category != .playback {
            try? session.setCategory(.playback, options: [.mixWithOthers])
            try? session.setActive(true)
            sessionReady = true
        }
    }

    /// Silences a word that is still playing, so a conversation line does not talk over it.
    func stop() {
        player?.stop()
        synthesizer.stopSpeaking(at: .immediate)
    }

    func say(_ text: String) {
        turn += 1
        if let url = clip(for: text), let next = try? AVAudioPlayer(contentsOf: url) {
            preparePlayback()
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
