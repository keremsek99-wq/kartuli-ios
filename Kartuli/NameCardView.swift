import KartuliKit
import SwiftUI
import UIKit

/// "Your name in Georgian": type a name, settle the letters Latin spelling leaves open, watch it being written, share
/// it as a video or an image. Free for everyone. The name stays on the device and is not saved.
struct NameCardView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var spelling = NameSpelling("")
    @State private var scene: NameCardScene?
    @FocusState private var focused: Bool

    private static let longest = 14
    private var language: String? { Locale.current.language.languageCode?.identifier }

    var body: some View {
        Screen {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    if scene == nil {
                        Text("Your name in Georgian")
                            .font(Typo.display(24))
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Button {
                            Haptic.tap()
                            scene = nil
                        } label: {
                            Label("Edit the name", systemImage: "chevron.left")
                                .font(Typo.display(16))
                                .foregroundStyle(Palette.muted)
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer(minLength: 8)
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Palette.muted)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Close")
                }
                if let scene {
                    NameCardPlayer(scene: scene)
                } else {
                    editor
                }
            }
        }
        .onAppear {
            guard name.isEmpty else { return }
            name = String(model.saved.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.longest))
            spelling = NameSpelling(name, language: language)
            #if DEBUG
            if let screen = AppModel.demoScreen, ["namecard", "namecardexport"].contains(screen) {
                for part in spelling.questions { spelling.pick(0, for: part) }
                scene = NameCardScene(name: name, words: spelling.words)
            }
            #endif
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    TextField("", text: $name, prompt: Text("First name").foregroundColor(Palette.locked))
                        .font(Typo.display(26))
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($focused)
                        .padding(.horizontal, 20)
                        .frame(height: 64)
                        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))
                        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Palette.amber, lineWidth: 2.5))
                        .onChange(of: name) { _, value in
                            if value.count > Self.longest { name = String(value.prefix(Self.longest)) }
                            spelling = NameSpelling(name, language: language, keeping: spelling)
                        }
                    word
                    ForEach(spelling.questions, id: \.self) { question($0) }
                }
                .padding(.bottom, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            PrimaryButton(title: "Write my name", enabled: spelling.isComplete) {
                focused = false
                scene = NameCardScene(name: name.trimmingCharacters(in: .whitespacesAndNewlines), words: spelling.words)
                Telemetry.record(.nameCardCreated)
            }
        }
    }

    /// The name so far. A letter with look-alikes switches on a tap; an open choice shows a question mark.
    private var word: some View {
        let count = max(1, spelling.parts.reduce(0) { $0 + max(1, $1.glyphs.count) })
        let width = min(46, (UIScreen.main.bounds.width - 48 - 32 - CGFloat(count - 1) * 4) / CGFloat(count))
        return VStack(spacing: 12) {
            if spelling.parts.isEmpty {
                Text("Type your name to see it.")
                    .font(Typo.display(16))
                    .foregroundStyle(Palette.muted)
                    .frame(height: 60)
            } else {
                HStack(spacing: 4) {
                    ForEach(Array(spelling.parts.enumerated()), id: \.offset) { index, part in
                        if part.isBreak {
                            Color.clear.frame(width: width / 2, height: 1)
                        } else if part.isOpen {
                            tile("?", width, open: true)
                        } else if !part.asks && part.options.count > 1 {
                            Button {
                                Haptic.tap()
                                spelling.cycle(index)
                            } label: { tile(part.glyphs.joined(), width, open: false) }
                                .buttonStyle(.plain)
                                .accessibilityHint(Text("Tap a letter to switch it to one that sounds alike."))
                        } else {
                            ForEach(Array(part.glyphs.enumerated()), id: \.offset) { _, glyph in tile(glyph, width, open: false) }
                        }
                    }
                }
                if spelling.parts.contains(where: { !$0.asks && $0.options.count > 1 }) {
                    Text("Tap a letter to switch it to one that sounds alike.")
                        .font(Typo.label(13))
                        .foregroundStyle(Palette.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Palette.cellar))
    }

    private func tile(_ glyph: String, _ width: CGFloat, open: Bool) -> some View {
        Text(verbatim: glyph)
            .font(Typo.georgian(width * 0.68))
            .foregroundStyle(open ? Palette.sky : Palette.amber)
            .frame(width: width, height: max(44, width * 1.32))
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Palette.raised))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(open ? Palette.sky : Color.clear, lineWidth: 2))
    }

    /// Latin spelling does not say which sound this is, so ask, with the course's own hint for each letter.
    private func question(_ index: Int) -> some View {
        let part = spelling.parts[index]
        return VStack(alignment: .leading, spacing: 10) {
            Text("How does “\(part.source.uppercased())” sound in your name?")
                .font(Typo.display(17))
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(Array(part.options.enumerated()), id: \.offset) { option, spelled in
                    let chosen = part.picked == option
                    Button {
                        Haptic.tap()
                        focused = false
                        spelling.pick(option, for: index)
                    } label: {
                        HStack(spacing: 10) {
                            if !spelled.isEmpty {
                                Text(verbatim: spelled)
                                    .font(Typo.georgian(26))
                                    .foregroundStyle(Palette.amber)
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                if spelled.isEmpty {
                                    Text("silent").font(Typo.display(16))
                                } else {
                                    Text(verbatim: LetterNames.sound(of: spelled)).font(Typo.display(16))
                                }
                                if let hint = LetterNames.letters[spelled]?.hint {
                                    Text(loc: hint)
                                        .font(Typo.label(11, weight: .medium))
                                        .foregroundStyle(Palette.muted)
                                        .lineLimit(2)
                                        .minimumScaleFactor(0.85)
                                        .multilineTextAlignment(.leading)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(Palette.text)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(chosen ? Palette.raised : Palette.cellar))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(chosen ? Palette.amber : Palette.line, lineWidth: chosen ? 2.5 : 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
        }
    }
}

/// Plays the card and shares it. The video is made while the card plays, so it is usually ready by the end.
private struct NameCardPlayer: View {
    let scene: NameCardScene
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started = Date()
    @State private var replayed = false
    @State private var playing = true
    @State private var video: URL?
    @State private var progress = 0.0
    @State private var failed = false
    @State private var attempt = 0
    @State private var sharing: Shared?

    private struct Shared: Identifiable {
        let url: URL
        var id: URL { url }
    }

    var body: some View {
        VStack(spacing: 14) {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !playing)) { timeline in
                let time = playing ? min(max(0, timeline.date.timeIntervalSince(started)), scene.duration) : scene.duration
                Canvas { context, size in
                    context.withCGContext { cg in
                        cg.scaleBy(x: size.width / NameCardScene.size.width, y: size.height / NameCardScene.size.height)
                        scene.draw(in: cg, at: time)
                    }
                }
            }
            .aspectRatio(9 / 16, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Palette.line, lineWidth: 1))
            .overlay(alignment: .topTrailing) {
                if !playing {
                    Button {
                        Haptic.tap()
                        replayed = true
                        started = Date()
                        playing = true
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Palette.text)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Palette.raised.opacity(0.85)))
                    }
                    .buttonStyle(.plain)
                    .padding(8)
                    .accessibilityLabel("Play again")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Your name in Georgian letters"))

            if failed {
                Text("The video could not be made. Try again.")
                    .font(Typo.label(14))
                    .foregroundStyle(Palette.pomegranate)
                    .multilineTextAlignment(.center)
            }
            if video == nil && !failed {
                VStack(spacing: 8) {
                    Text("Preparing the video…")
                        .font(Typo.display(16))
                        .foregroundStyle(Palette.muted)
                    ProgressView(value: progress).tint(Palette.amber)
                }
                .frame(height: 66)
            } else {
                PrimaryButton(title: "Share video") {
                    if let video {
                        sharing = Shared(url: video)
                    } else {
                        failed = false
                        attempt += 1
                    }
                }
            }
            Button {
                Haptic.tap()
                if let url = try? NameCardExport.image(scene) { sharing = Shared(url: url) }
            } label: {
                Text("Share image")
                    .font(Typo.display(16))
                    .foregroundStyle(Palette.amber)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .task(id: started) {
            // With Reduce Motion the finished card is shown at once; replay is there for whoever wants it.
            if reduceMotion && !replayed { playing = false; return }
            try? await Task.sleep(for: .seconds(scene.duration + 0.1))
            guard !Task.isCancelled else { return }
            playing = false
        }
        .task(id: attempt) { await makeVideo() }
        .sheet(item: $sharing) { item in
            ShareSheet(url: item.url) { Telemetry.record(.nameCardShared) }
                .presentationDetents([.medium, .large])
        }
    }

    private func makeVideo() async {
        progress = 0
        let scene = scene
        let work = Task.detached(priority: .userInitiated) {
            try await NameCardExport.video(scene) { value in
                Task { @MainActor in progress = value }
            }
        }
        do {
            // Leaving the card stops the work.
            let url = try await withTaskCancellationHandler { try await work.value } onCancel: { work.cancel() }
            video = url
            #if DEBUG
            if AppModel.demoScreen == "namecardexport" { Self.keepForScreenshots(url, scene) }
            #endif
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }

    #if DEBUG
    /// `-demoScreen namecardexport`: leaves the files in Documents, where scripts/small_screens.sh picks them up.
    private static func keepForScreenshots(_ video: URL, _ scene: NameCardScene) {
        guard let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let image = try? NameCardExport.image(scene)
        for url in [image, video].compactMap({ $0 }) {
            let target = folder.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: target)
            try? FileManager.default.copyItem(at: url, to: target)
        }
    }
    #endif
}

/// The system share sheet. SwiftUI's ShareLink does not say whether anything was shared; this does.
private struct ShareSheet: UIViewControllerRepresentable {
    let url: URL
    let onShared: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        controller.completionWithItemsHandler = { _, completed, _, _ in
            if completed { onShared() }
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
