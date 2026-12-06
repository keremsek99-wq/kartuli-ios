import SwiftUI
import KartuliKit

/// A short unit of sentences built on one frame: meet the frame, fill each gap, then listen and pick the meaning.
struct PhraseUnitView: View {
    enum Step: Hashable {
        case intro
        case gap(Int)
        case hear(Int)
        case win
    }

    @EnvironmentObject private var model: AppModel
    let unit: PhraseUnit
    private let steps: [Step]
    @State private var position = 0

    init(unit: PhraseUnit) {
        self.unit = unit
        var built: [Step] = [.intro]
        built += unit.phrases.indices.map { Step.gap($0) }
        if Speaker.shared.canSpeak {
            // Fixed order: this initializer can run again while the unit is on screen, and a fresh
            // shuffle would move the steps under the learner.
            let heard = unit.phrases.indices.filter { !unit.phrases[$0].endsWithName }.reversed().prefix(3)
            built += heard.map { Step.hear($0) }
        }
        built.append(.win)
        steps = built
    }

    private func advance() {
        if position + 1 < steps.count { position += 1 }
    }

    var body: some View {
        let step = steps[position]
        Screen {
            VStack(alignment: .leading, spacing: 20) {
                if step != .win {
                    CloseBar(total: steps.count - 1, done: position + 1) { model.route = .home }
                }
                Group {
                    switch step {
                    case .intro:
                        PhraseIntroStep(unit: unit, name: model.nameGlyphs.joined(), onNext: advance)
                    case .gap(let index):
                        PhraseGapStep(phrase: unit.phrases[index], name: model.nameGlyphs.joined(), latinName: model.saved.name, onNext: advance)
                    case .hear(let index):
                        PhraseHearStep(phrase: unit.phrases[index], unit: unit, onNext: advance)
                    case .win:
                        PhraseWinStep(unit: unit, name: model.nameGlyphs.joined(), latinName: model.saved.name) {
                            model.finishPhrases(unit.id)
                            model.route = .home
                        }
                    }
                }
                .id(position)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: position)
    }
}

/// The sentence as running text. The gap shows as a line until `filled` is given.
private func sentence(_ phrase: Phrase, name: String, filled: String?, gapInk: Color) -> Text {
    var text = Text("")
    for (index, part) in phrase.parts.enumerated() {
        if index > 0 { text = text + Text(" ") }
        if part.isGap {
            text = text + Text(filled ?? "＿＿").foregroundColor(gapInk)
        } else {
            text = text + Text(part.text)
        }
        text = text + Text(part.trailing)
    }
    if phrase.endsWithName && !name.isEmpty {
        text = text + Text(" " + name).foregroundColor(Palette.amber)
    }
    return text
}

private func meaning(_ phrase: Phrase, latinName: String) -> String {
    phrase.endsWithName && !latinName.isEmpty ? "\(loc(phrase.meaning)) \(latinName)" : loc(phrase.meaning)
}

private struct SpeakerButton: View {
    let text: String
    var size: CGFloat = 52

    var body: some View {
        Button {
            Haptic.tap()
            Speaker.shared.say(text)
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: size * 0.38, weight: .bold))
                .foregroundStyle(Palette.night)
        }
        .buttonStyle(Press3D(fill: Palette.sky, edge: Palette.skyEdge, radius: size / 2, depth: 5))
        .frame(width: size, height: size + 5)
        .accessibilityLabel("Hear it")
    }
}

// MARK: - Intro

private struct PhraseIntroStep: View {
    let unit: PhraseUnit
    let name: String
    let onNext: () -> Void

    var body: some View {
        let first = unit.phrases[0]
        VStack(alignment: .leading, spacing: 20) {
            Text("Your letters make sentences now")
                .font(Typo.display(30))
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 18) {
                Text(verbatim: loc(unit.title).uppercased(with: Locale.current))
                    .font(Typo.label(13))
                    .tracking(1)
                    .foregroundStyle(Palette.violet)
                Text(unit.frame)
                    .font(Typo.georgian(44))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                Text(unit.frameLatin)
                    .font(Typo.display(22))
                    .foregroundStyle(Palette.muted)
                Rectangle()
                    .fill(Palette.line)
                    .frame(height: 2)
                    .padding(.horizontal, 30)
                HStack(spacing: 14) {
                    SpeakerButton(text: first.glyph)
                    VStack(alignment: .leading, spacing: 2) {
                        sentence(first, name: name, filled: first.gap, gapInk: Palette.text)
                            .font(Typo.georgian(24, weight: 600))
                        Text(loc: first.meaning)
                            .font(Typo.label(14))
                            .foregroundStyle(Palette.muted)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Fit.height(28))
            .padding(.horizontal, 16)
            .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Palette.cellar))
            Spacer(minLength: 0)
            PrimaryButton(title: "Try it", action: onNext)
        }
    }
}

// MARK: - Fill the gap

private struct PhraseGapStep: View {
    let phrase: Phrase
    let name: String
    let latinName: String
    let onNext: () -> Void
    @State private var options: [String] = []
    @State private var picked: String?

    var body: some View {
        let done = picked != nil
        let right = picked == phrase.gap
        VStack(alignment: .leading, spacing: 18) {
            Text("Say it in Georgian")
                .font(Typo.display(30))
            VStack(spacing: 16) {
                Text(meaning(phrase, latinName: latinName))
                    .font(Typo.display(22))
                    .foregroundStyle(Palette.muted)
                    .multilineTextAlignment(.center)
                sentence(phrase, name: name, filled: done ? phrase.gap : nil, gapInk: done ? (right ? Palette.vine : Palette.amber) : Palette.violet)
                    .font(Typo.georgian(34))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) {
                    SpeakerButton(text: phrase.glyph, size: 44)
                    Text(phrase.latin)
                        .font(Typo.display(19))
                        .tracking(1)
                }
                .opacity(done ? 1 : 0)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Fit.height(24))
            .padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Palette.cellar))

            VStack(spacing: Fit.height(19)) {
                ForEach(options, id: \.self) { option in
                    let isRight = option == phrase.gap
                    let show = done && (isRight || option == picked)
                    Button {
                        guard picked == nil else { return }
                        picked = option
                        if isRight { Haptic.good() } else { Haptic.bad() }
                        Speaker.shared.say(phrase.glyph)
                    } label: {
                        Text(option)
                            .font(Typo.georgian(28, weight: 600))
                            .foregroundStyle(show ? Palette.night : Palette.text)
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
                Text(done ? (right ? "That's it." : "The word was \(phrase.gap).") : "Pick the missing word")
                    .font(Typo.display(19))
                    .foregroundStyle(done ? (right ? Palette.vine : Palette.amber) : Palette.muted)
                PrimaryButton(title: "Next", enabled: done, action: onNext)
            }
        }
        .onAppear {
            if options.isEmpty { options = ([phrase.gap] + phrase.wrong).shuffled() }
        }
    }
}

// MARK: - Listen and pick the meaning

private struct PhraseHearStep: View {
    let phrase: Phrase
    let unit: PhraseUnit
    let onNext: () -> Void
    @State private var options: [String] = []
    @State private var picked: String?

    var body: some View {
        let done = picked != nil
        let right = picked == phrase.meaning
        VStack(alignment: .leading, spacing: 18) {
            Text("What did you hear?")
                .font(Typo.display(30))
            VStack(spacing: 14) {
                SpeakerButton(text: phrase.glyph, size: 84)
                Text(done ? phrase.glyph : " ")
                    .font(Typo.georgian(28, weight: 600))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Fit.height(24))
            .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Palette.cellar))

            VStack(spacing: Fit.height(19)) {
                ForEach(options, id: \.self) { option in
                    let isRight = option == phrase.meaning
                    let show = done && (isRight || option == picked)
                    Button {
                        guard picked == nil else { return }
                        picked = option
                        if isRight { Haptic.good() } else { Haptic.bad() }
                    } label: {
                        Text(loc: option)
                            .font(Typo.display(19))
                            .multilineTextAlignment(.center)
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
                Text(done ? (right ? "Good ear." : "It meant: \(loc(phrase.meaning))") : "Listen, then pick the meaning")
                    .font(Typo.display(19))
                    .foregroundStyle(done ? (right ? Palette.vine : Palette.amber) : Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryButton(title: "Next", enabled: done, action: onNext)
            }
        }
        .onAppear {
            guard options.isEmpty else { return }
            let others = unit.phrases.filter { $0 != phrase && !$0.endsWithName }.map { $0.meaning }.shuffled().prefix(2)
            options = ([phrase.meaning] + others).shuffled()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { Speaker.shared.say(phrase.glyph) }
        }
    }
}

// MARK: - Win

private struct PhraseWinStep: View {
    let unit: PhraseUnit
    let name: String
    let latinName: String
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 4) {
                Text("ყოჩაღ")
                    .font(Typo.georgian(40))
                    .foregroundStyle(Palette.amber)
                Text("You can say these now")
                    .font(Typo.display(26))
                Text("Sealed in a qvevri. Open it when it has rested.")
                    .font(Typo.label(14))
                    .foregroundStyle(Palette.muted)
                    .padding(.top, 4)
            }
            .padding(.top, 20)
            VStack(spacing: 8) {
                ForEach(unit.phrases, id: \.glyph) { phrase in
                    HStack(spacing: 12) {
                        SpeakerButton(text: phrase.glyph, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            sentence(phrase, name: name, filled: phrase.gap, gapInk: Palette.text)
                                .font(Typo.georgian(20, weight: 600))
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                            Text(meaning(phrase, latinName: latinName))
                                .font(Typo.label(13))
                                .foregroundStyle(Palette.muted)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.cellar))
                }
            }
            Spacer(minLength: 0)
            PrimaryButton(title: "Done", action: onDone)
        }
    }
}
