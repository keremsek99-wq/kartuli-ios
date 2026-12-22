import AVFoundation
import SwiftUI
import KartuliKit

/// Plays a conversation's recordings, one line or all of them in turn, and says which line is sounding.
@MainActor
final class ConversationPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    /// The number of the line that is sounding now.
    @Published private(set) var current: Int?
    @Published private(set) var playingAll = false
    private var queue: [ConversationLine] = []
    private var player: AVAudioPlayer?
    private var pause: Task<Void, Never>?

    func play(_ line: ConversationLine) {
        stop()
        queue = [line]
        next()
    }

    func playAll(_ lines: [ConversationLine]) {
        stop()
        queue = lines
        playingAll = true
        next()
    }

    func stop() {
        pause?.cancel()
        pause = nil
        player?.stop()
        player = nil
        queue = []
        current = nil
        playingAll = false
    }

    private func next() {
        while !queue.isEmpty {
            let line = queue.removeFirst()
            guard let url = Bundle.main.url(forResource: line.clip, withExtension: "mp3"),
                  let clip = try? AVAudioPlayer(contentsOf: url) else { continue }
            Speaker.shared.stop()
            Speaker.shared.preparePlayback()
            clip.delegate = self
            player = clip
            current = line.number
            clip.play()
            return
        }
        player = nil
        current = nil
        playingAll = false
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let finished = ObjectIdentifier(player)
        Task { @MainActor in self.didFinish(finished) }
    }

    private func didFinish(_ finished: ObjectIdentifier) {
        guard let player, ObjectIdentifier(player) == finished else { return }
        guard !queue.isEmpty else {
            self.player = nil
            current = nil
            playingAll = false
            return
        }
        // A short breath between the two speakers, as in a real exchange.
        pause = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            self?.next()
        }
    }
}

/// A conversation: listen to it line by line, then pick what three of its lines mean by ear.
struct ConversationView: View {
    enum Step: Hashable {
        case listen
        case hear(Int)
        case win
    }

    @EnvironmentObject private var model: AppModel
    let conversation: Conversation
    private let steps: [Step]
    @State private var position = 0
    @StateObject private var player = ConversationPlayer()

    init(conversation: Conversation) {
        self.conversation = conversation
        var built: [Step] = [.listen]
        built += conversation.quizLines.indices.map { Step.hear($0) }
        built.append(.win)
        steps = built
    }

    private func advance() {
        player.stop()
        if position + 1 < steps.count { position += 1 }
    }

    var body: some View {
        let step = steps[position]
        Screen {
            VStack(alignment: .leading, spacing: 16) {
                if step != .win {
                    CloseBar(total: steps.count - 1, done: position + 1) {
                        player.stop()
                        model.route = .home
                    }
                }
                Group {
                    switch step {
                    case .listen:
                        ConversationListenStep(conversation: conversation, player: player, onNext: advance)
                    case .hear(let index):
                        ConversationHearStep(line: conversation.quizLines[index], conversation: conversation, player: player, onNext: advance)
                    case .win:
                        ConversationWinStep(conversation: conversation) {
                            model.finishConversation(conversation.id)
                            model.route = .home
                        }
                    }
                }
                .id(position)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: position)
        .onDisappear { player.stop() }
        #if DEBUG
        .onAppear {
            // Any step (scripts/small_screens.sh), or the quiz and the end for the screenshots.
            if UserDefaults.standard.object(forKey: "demoStep") != nil {
                position = min(max(0, UserDefaults.standard.integer(forKey: "demoStep")), steps.count - 1)
            } else if AppModel.demoScreen == "conversationquiz" {
                position = 1
            } else if AppModel.demoScreen == "conversationwin" {
                position = steps.count - 1
            }
        }
        #endif
    }
}

// MARK: - Listen

private struct ConversationListenStep: View {
    let conversation: Conversation
    @ObservedObject var player: ConversationPlayer
    let onNext: () -> Void
    @State private var revealed: Set<Int> = []
    @State private var showAll = false

    var body: some View {
        let playTitle: LocalizedStringKey = player.playingAll ? "Stop" : "Play all"
        let meaningsTitle: LocalizedStringKey = showAll ? "Hide meanings" : "Show meanings"
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(loc: conversation.title)
                    .font(Typo.display(28))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("Tap a line to hear it and see what it means")
                    .font(Typo.label(14))
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        ForEach(conversation.lines, id: \.number) { line in
                            LineBubble(
                                line: line,
                                role: loc(conversation.role(of: line)),
                                showMeaning: showAll || revealed.contains(line.number),
                                sounding: player.current == line.number
                            ) {
                                Haptic.tap()
                                revealed.insert(line.number)
                                player.play(line)
                            }
                            .id(line.number)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onChange(of: player.current) { _, now in
                    guard let now else { return }
                    withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(now, anchor: .center) }
                }
            }
            HStack(spacing: 12) {
                Button {
                    Haptic.tap()
                    if player.playingAll { player.stop() } else { player.playAll(conversation.lines) }
                } label: {
                    Label(playTitle, systemImage: player.playingAll ? "stop.fill" : "play.fill")
                        .font(Typo.display(17))
                        .foregroundStyle(Palette.night)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 8)
                }
                .buttonStyle(Press3D(fill: Palette.sky, edge: Palette.skyEdge, radius: 20, depth: 5))
                .frame(height: 54)
                Button {
                    Haptic.tap()
                    withAnimation(.easeInOut(duration: 0.2)) { showAll.toggle() }
                } label: {
                    Text(meaningsTitle)
                        .font(Typo.display(17))
                        .foregroundStyle(Palette.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.horizontal, 8)
                }
                .buttonStyle(Press3D(fill: Palette.raised, edge: Palette.deep, radius: 20, depth: 5))
                .frame(height: 54)
            }
            PrimaryButton(title: "Next", action: onNext)
        }
        #if DEBUG
        .onAppear {
            // The screenshot shows a line or two opened, so both looks of a bubble can be checked.
            if AppModel.demoScreen == "conversation" { revealed = [1, 2] }
        }
        #endif
    }
}

/// One line as a speech bubble: the local on the left in sky, the learner's side on the right in amber.
/// Georgian first; the Latin spelling and the meaning appear once the line has been tapped.
private struct LineBubble: View {
    let line: ConversationLine
    let role: String
    let showMeaning: Bool
    let sounding: Bool
    let onTap: () -> Void

    var body: some View {
        let mine = line.voice == .giorgi
        let ink = mine ? Palette.amber : Palette.sky
        let side: Edge.Set = mine ? .leading : .trailing
        let align: TextAlignment = mine ? .trailing : .leading
        Button(action: onTap) {
            VStack(alignment: mine ? .trailing : .leading, spacing: 4) {
                Text(verbatim: role)
                    .font(Typo.label(12))
                    .foregroundStyle(ink)
                Text(verbatim: line.glyph)
                    .font(Typo.georgian(20, weight: 600))
                    .foregroundStyle(Palette.text)
                    .multilineTextAlignment(align)
                    .fixedSize(horizontal: false, vertical: true)
                if showMeaning {
                    Text(verbatim: line.latin)
                        .font(Typo.label(13, weight: .regular))
                        .foregroundStyle(Palette.muted)
                        .multilineTextAlignment(align)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(loc: line.meaning)
                        .font(Typo.label(14))
                        .foregroundStyle(Palette.text)
                        .multilineTextAlignment(align)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(mine ? Palette.raised : Palette.cellar))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(sounding ? ink : Color.clear, lineWidth: 2))
            .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
            .padding(side, 36)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Hear it"))
    }
}

// MARK: - Listen and pick the meaning

private struct ConversationHearStep: View {
    let line: ConversationLine
    let conversation: Conversation
    @ObservedObject var player: ConversationPlayer
    let onNext: () -> Void
    @State private var options: [String] = []
    @State private var picked: String?

    var body: some View {
        let done = picked != nil
        let right = picked == line.meaning
        VStack(alignment: .leading, spacing: 18) {
            Text("What did you hear?")
                .font(Typo.display(30))
            VStack(spacing: 14) {
                Button {
                    Haptic.tap()
                    player.play(line)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Palette.night)
                }
                .buttonStyle(Press3D(fill: Palette.sky, edge: Palette.skyEdge, radius: 42, depth: 5))
                .frame(width: 84, height: 89)
                .accessibilityLabel("Hear it")
                Text(verbatim: done ? line.glyph : " ")
                    .font(Typo.georgian(26, weight: 600))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Fit.height(24))
            .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Palette.cellar))

            VStack(spacing: Fit.height(19)) {
                ForEach(options, id: \.self) { option in
                    let isRight = option == line.meaning
                    let show = done && (isRight || option == picked)
                    Button {
                        guard picked == nil else { return }
                        picked = option
                        if isRight { Haptic.good() } else { Haptic.bad() }
                    } label: {
                        Text(loc: option)
                            .font(Typo.display(18))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.7)
                            .foregroundStyle(show ? Palette.night : Palette.text)
                            .padding(.horizontal, 10)
                    }
                    .buttonStyle(
                        Press3D(
                            fill: !show ? Palette.raised : (isRight ? Palette.vine : Palette.pomegranate),
                            edge: !show ? Palette.deep : (isRight ? Palette.vineEdge : Palette.pomegranateEdge),
                            radius: 24,
                            depth: 7
                        )
                    )
                    .frame(height: Fit.height(66))
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 12) {
                Text(done ? (right ? "Good ear." : "It meant: \(loc(line.meaning))") : "Listen, then pick the meaning")
                    .font(Typo.display(19))
                    .foregroundStyle(done ? (right ? Palette.vine : Palette.amber) : Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryButton(title: "Next", enabled: done, action: onNext)
            }
        }
        .onAppear {
            guard options.isEmpty else { return }
            let others = conversation.lines.filter { $0 != line }.map { $0.meaning }.shuffled().prefix(2)
            options = ([line.meaning] + others).shuffled()
            Task {
                try? await Task.sleep(for: .milliseconds(450))
                player.play(line)
            }
        }
    }
}

// MARK: - Win

private struct ConversationWinStep: View {
    let conversation: Conversation
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 0)
            Image(systemName: conversation.symbol)
                .font(.system(size: 40, weight: .bold))
                .foregroundStyle(Palette.night)
                .frame(width: 96, height: 96)
                .background(Circle().fill(Palette.amber))
            VStack(spacing: 6) {
                Text(verbatim: "ყოჩაღ")
                    .font(Typo.georgian(40))
                    .foregroundStyle(Palette.amber)
                Text("You followed a whole conversation")
                    .font(Typo.display(26))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Text(loc: conversation.title)
                    Text(verbatim: "·")
                    Text("Lines: \(conversation.lines.count)")
                }
                .font(Typo.label(14))
                .foregroundStyle(Palette.muted)
                .padding(.top, 4)
                Text("Play it again any time from Home.")
                    .font(Typo.label(14))
                    .foregroundStyle(Palette.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            PrimaryButton(title: "Done", action: onDone)
        }
        .frame(maxWidth: .infinity)
    }
}
