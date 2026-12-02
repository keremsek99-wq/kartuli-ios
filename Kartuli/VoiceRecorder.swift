import AVFoundation

/// One short take of the learner's own voice, kept in a temporary file on the device so it can be
/// played back next to the recording. Nothing is uploaded and the take is erased when the jar closes.
@MainActor
final class VoiceRecorder: ObservableObject {
    static let limit: TimeInterval = 6

    @Published private(set) var isRecording = false
    @Published private(set) var hasTake = false
    @Published private(set) var denied = false

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private let url = FileManager.default.temporaryDirectory.appendingPathComponent("kartuli-take.m4a")

    func toggle() {
        if isRecording {
            stop()
        } else {
            Task { await start() }
        }
    }

    private func start() async {
        guard await AVAudioApplication.requestRecordPermission() else {
            denied = true
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 22_050,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
            ]
            let next = try AVAudioRecorder(url: url, settings: settings)
            guard next.record(forDuration: Self.limit) else { return }
            player?.stop()
            recorder = next
            hasTake = false
            isRecording = true
            // The recorder stops itself at the limit; this brings the button back in step with it.
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: UInt64((Self.limit + 0.2) * 1_000_000_000))
                guard let self, self.recorder === next, self.isRecording else { return }
                self.stop()
            }
        } catch {
            isRecording = false
        }
    }

    func stop() {
        guard let recorder else { return }
        recorder.stop()
        self.recorder = nil
        isRecording = false
        hasTake = FileManager.default.fileExists(atPath: url.path)
        // Back to plain playback, so the clips come out of the loudspeaker at full volume.
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
    }

    func playTake() {
        guard hasTake, !isRecording, let next = try? AVAudioPlayer(contentsOf: url) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        player = next
        next.play()
    }

    /// Forget the take: called when moving to the next word and when the jar closes.
    func clear() {
        stop()
        player?.stop()
        player = nil
        try? FileManager.default.removeItem(at: url)
        hasTake = false
    }
}
