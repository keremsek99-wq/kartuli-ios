import SwiftUI
import KartuliKit

struct CellarView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var opening: Jar?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { context in
            let now = context.date
            let ready = model.readyJars(now: now)
            ZStack {
                Palette.night.ignoresSafeArea()
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Marani")
                                .font(Typo.display(26))
                            Text("მარანი")
                                .font(Typo.georgian(18, weight: 600))
                                .foregroundStyle(Palette.muted)
                        }
                        Spacer()
                        if !ready.isEmpty {
                            Chip(text: "\(ready.count) ready", ink: Palette.night, fill: Palette.amber)
                        }
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(Palette.muted)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Close")
                    }
                    if !model.saved.jars.isEmpty {
                        // The cellar in plain words, for anyone who has not met the idea before.
                        Text("Each lesson's words rest here, then come back for a review: after a day, then two, then four. Words you remember three times go to your table, and are tasted once more after 10 days and after a month.")
                            .font(Typo.label(14))
                            .foregroundStyle(Palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if model.saved.jars.isEmpty {
                        Spacer()
                        Text("Finish a lesson and its words are sealed here to rest.")
                            .font(Typo.display(19))
                            .foregroundStyle(Palette.muted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                        Spacer()
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                                ForEach(model.saved.jars) { jar in
                                    JarCard(jar: jar, status: Cellar.status(of: jar, now: now, unit: model.restUnit), fast: model.fastRest)
                                }
                            }
                        }
                        PrimaryButton(title: ready.isEmpty ? "Nothing is ready yet" : "Open what’s ready", enabled: !ready.isEmpty) {
                            opening = ready.first
                        }
                    }
                }
                .padding(24)
                .foregroundStyle(Palette.text)
            }
        }
        .fullScreenCover(item: $opening) { jar in
            OpenJarView(jar: jar)
                .environmentObject(model)
        }
    }
}

struct JarCard: View {
    let jar: Jar
    let status: JarStatus
    let fast: Bool

    private var caption: String {
        switch status {
        case .served: return String(localized: "on the table")
        case .ready: return String(localized: "ready")
        case .resting(let left): return fast ? String(localized: "\(left) min") : (left == 1 ? String(localized: "tomorrow") : String(localized: "\(left) days"))
        }
    }

    var body: some View {
        let isReady = status == .ready
        let isServed = status == .served
        VStack(spacing: 6) {
            // Resting jars sleep in the floor, ready ones wake up (the only ones that move), served ones are content.
            Kvi(
                mood: isServed ? .calm : (isReady ? .wake : .sleep),
                level: isServed ? 0.25 : 0.9,
                clay: isServed ? Palette.vineEdge : (isReady ? Palette.amberEdge : Palette.edge),
                liquid: isServed ? Palette.vine : (isReady ? Palette.amber : Palette.violetEdge),
                lid: isServed ? nil : (isReady ? Palette.text : Palette.violet),
                animated: isReady
            )
            .frame(width: 72, height: 72)
            Text(jar.label)
                .font(Typo.georgian(17))
                .foregroundStyle(isReady ? Palette.amber : (isServed ? Palette.text : Palette.muted))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(verbatim: caption)
                .font(Typo.label(11))
                .foregroundStyle(isReady ? Palette.amber : (isServed ? Palette.vine : Palette.violet))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(isReady ? Palette.raised : Palette.cellar))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(isReady ? Palette.amber : Color.clear, lineWidth: 3))
        .accessibilityElement()
        .accessibilityLabel("\(jar.label), \(caption)")
    }
}

/// Opening a jar: every word is recalled with nothing to lean on, then checked.
struct OpenJarView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let jar: Jar
    @State private var index = 0
    @State private var lifted = false
    @State private var missed = 0
    @State private var finished = false
    @StateObject private var voice = VoiceRecorder()

    private var word: Word { jar.words[min(index, jar.words.count - 1)] }

    /// The first opening asks for the skill the lesson taught: read the Georgian, recall the meaning.
    /// Later openings ask for the harder one: see the meaning, say the Georgian.
    private var reading: Bool { jar.restDays <= Cellar.ladder[0] }

    private func answer(had: Bool) {
        if !had { missed += 1 }
        voice.clear()
        if index + 1 < jar.words.count {
            index += 1
            lifted = false
        } else {
            model.record(opening: jar, success: missed == 0)
            finished = true
        }
    }

    var body: some View {
        Screen {
            if jar.words.isEmpty {
                VStack {
                    Spacer()
                    PrimaryButton(title: "Close") { dismiss() }
                }
            } else if finished {
                result
            } else {
                question
            }
        }
        .onDisappear { voice.clear() }
    }

    private var question: some View {
        VStack(spacing: 20) {
            CloseBar(total: jar.words.count, done: index + 1) { dismiss() }
            VStack(spacing: 12) {
                Kvi(mood: lifted ? .wake : .calm, level: 0.9, lid: lifted ? nil : Palette.text)
                    .frame(width: Fit.height(170), height: Fit.height(170))
                Text(lifted ? "WERE YOU RIGHT?" : (reading ? "NO HINTS · WHAT DOES IT MEAN?" : "NO HINTS · SAY IT IN GEORGIAN"))
                    .font(Typo.label(12))
                    .tracking(1)
                    .foregroundStyle(Palette.muted)
                if lifted {
                    Text(word.glyph)
                        .font(Typo.georgian(word.glyph.contains(" ") ? 36 : 52))
                        .foregroundStyle(Palette.amber)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .lineLimit(word.glyph.contains(" ") ? 2 : 1)
                    Text("\(word.latin) · \(loc(word.meaning))")
                        .font(Typo.display(18, weight: 600))
                        .foregroundStyle(Palette.muted)
                } else if reading {
                    Text(word.glyph)
                        .font(Typo.georgian(word.glyph.contains(" ") ? 36 : 52))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .lineLimit(word.glyph.contains(" ") ? 2 : 1)
                } else {
                    Text(loc: word.meaning)
                        .font(Typo.display(40))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(20)
            .background(RoundedRectangle(cornerRadius: 36, style: .continuous).fill(Palette.cellar))

            if lifted {
                if voice.hasTake {
                    HStack(spacing: 12) {
                        compareButton("You", icon: "person.wave.2.fill", fill: Palette.pomegranate, edge: Palette.pomegranateEdge) {
                            voice.playTake()
                        }
                        compareButton("Georgian voice", icon: "speaker.wave.2.fill", fill: Palette.sky, edge: Palette.skyEdge) {
                            Speaker.shared.say(word.glyph)
                        }
                    }
                }
                HStack(spacing: 12) {
                    Button {
                        Haptic.tap()
                        answer(had: false)
                    } label: {
                        Text("Not yet")
                            .font(Typo.display(18))
                            .foregroundStyle(Palette.night)
                    }
                    .buttonStyle(Press3D(fill: Palette.violet, edge: Palette.violetEdge, radius: 22, depth: 7))
                    .frame(height: 79)
                    Button {
                        Haptic.good()
                        answer(had: true)
                    } label: {
                        Text("I had it")
                            .font(Typo.display(18))
                            .foregroundStyle(Palette.night)
                    }
                    .buttonStyle(Press3D(fill: Palette.vine, edge: Palette.vineEdge, radius: 22, depth: 7))
                    .frame(height: 79)
                }
            } else {
                if !voice.denied && !reading {
                    Button {
                        Haptic.tap()
                        voice.toggle()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: voice.isRecording ? "stop.fill" : "mic.fill")
                                .font(.system(size: 17, weight: .bold))
                            Text(voice.isRecording ? "Stop" : (voice.hasTake ? "Record again" : "Record yourself (optional)"))
                                .font(Typo.display(16))
                        }
                        .foregroundStyle(Palette.night)
                    }
                    .buttonStyle(
                        Press3D(
                            fill: voice.isRecording ? Palette.pomegranate : Palette.violet,
                            edge: voice.isRecording ? Palette.pomegranateEdge : Palette.violetEdge,
                            radius: 20,
                            depth: 6
                        )
                    )
                    .frame(height: 58)
                    .accessibilityLabel(voice.isRecording ? "Stop recording" : "Record yourself saying it")
                }
                PrimaryButton(title: reading ? "I know it · lift the lid" : "I said it · lift the lid") {
                    voice.stop()
                    lifted = true
                    Speaker.shared.say(word.glyph)
                }
            }
        }
    }

    private func compareButton(_ title: LocalizedStringKey, icon: String, fill: Color, edge: Color, action: @escaping () -> Void) -> some View {
        Button {
            Haptic.tap()
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                Text(title)
                    .font(Typo.display(15))
            }
            .foregroundStyle(Palette.night)
        }
        .buttonStyle(Press3D(fill: fill, edge: edge, radius: 18, depth: 5))
        .frame(height: 51)
    }

    private var result: some View {
        let clean = missed == 0
        let after = model.saved.jars.first { $0.id == jar.id }
        let served = after?.served ?? false
        // `jar` is the jar as it was opened: already on the table means this was a tasting.
        let tasting = jar.served
        let aged = tasting && clean && after.map { Cellar.due(of: $0) == nil } == true
        return VStack(spacing: 18) {
            Spacer()
            // A slip is no failure: the jar just goes back to sleep for a day.
            Kvi(
                mood: clean ? (served ? .table : .happy) : .sleep,
                level: clean ? 0.25 : 0.9,
                clay: clean ? Palette.vineEdge : Palette.edge,
                liquid: clean ? Palette.vine : Palette.violetEdge,
                lid: clean ? nil : Palette.violet
            )
            .frame(width: 180, height: 180)
            Group {
                if tasting {
                    Text(clean ? (aged ? "Aged" : "Still yours") : "Back tomorrow")
                } else {
                    Text(clean ? (served ? "To the table" : "Sealed for longer") : "Sealed again")
                }
            }
            .font(Typo.display(32))
            Group {
                if tasting {
                    if !clean {
                        Text("\(missed) of \(jar.words.count) slipped. They stay on your table and come back tomorrow.")
                    } else if aged {
                        Text("A month on, every word was still there. They stay on your table for good.")
                    } else {
                        Text("Every word was still there. One more tasting in \(after?.restDays ?? Cellar.tastings[Cellar.tastings.count - 1]) days.")
                    }
                } else {
                    Text(clean
                         ? (served ? "These words are yours now." : "Every word was there. This jar rests longer before the next opening.")
                         : "\(missed) of \(jar.words.count) slipped. It rests one more day, then you try again.")
                }
            }
            .font(Typo.label(16, weight: .medium))
            .foregroundStyle(Palette.muted)
            .multilineTextAlignment(.center)
            Spacer()
            PrimaryButton(title: "Back to the cellar") { dismiss() }
        }
    }
}
