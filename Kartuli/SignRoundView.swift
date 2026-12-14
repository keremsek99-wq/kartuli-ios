import SwiftUI
import KartuliKit

/// Ten street signs in a row. No lives; a run of right answers builds a combo that lasts only for this round.
struct SignRoundView: View {
    @EnvironmentObject private var model: AppModel
    let round: SignRound
    @State private var questions: [SignRound.Question] = []
    @State private var index = 0
    @State private var picked: String?
    @State private var correct = 0
    @State private var combo = 0
    @State private var bestCombo = 0
    @State private var finished = false

    private var question: SignRound.Question? { questions.indices.contains(index) ? questions[index] : nil }

    private func start() {
        questions = round.questions(seed: UInt64.random(in: 1...UInt64.max))
        index = 0
        picked = nil
        correct = 0
        combo = 0
        bestCombo = 0
        finished = false
    }

    private func pick(_ option: String) {
        guard picked == nil, let question else { return }
        picked = option
        if option == question.word.meaning {
            correct += 1
            combo += 1
            bestCombo = max(bestCombo, combo)
            Haptic.good()
        } else {
            combo = 0
            Haptic.bad()
        }
        Speaker.shared.say(question.word.glyph)
    }

    private func next() {
        if index + 1 < questions.count {
            index += 1
            picked = nil
        } else {
            model.recordSigns(round.id, stars: SignRound.stars(correct: correct, of: questions.count))
            finished = true
        }
    }

    var body: some View {
        Screen {
            if finished {
                result
            } else {
                play
            }
        }
        .onAppear {
            if questions.isEmpty { start() }
        }
    }

    private var play: some View {
        let done = picked != nil
        let right = picked == question?.word.meaning
        return VStack(alignment: .leading, spacing: 18) {
            CloseBar(total: max(questions.count, 1), done: index + 1) { model.route = .home }
            HStack {
                Text("What does the sign say?")
                    .font(Typo.display(26))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if combo > 1 {
                    Chip(text: "\(combo) in a row", ink: Palette.pomegranate)
                }
            }
            sign(question?.word.glyph ?? "", latin: done ? (question?.word.latin ?? "") : nil)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 2), spacing: 21) {
                ForEach(question?.options ?? [], id: \.self) { option in
                    let isRight = option == question?.word.meaning
                    let show = done && (isRight || option == picked)
                    Button {
                        pick(option)
                    } label: {
                        Text(loc: option)
                            .font(Typo.display(18))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.7)
                            .foregroundStyle(show ? Palette.night : Palette.text)
                            .padding(.horizontal, 8)
                    }
                    .buttonStyle(
                        Press3D(
                            fill: !show ? Palette.raised : (isRight ? Palette.vine : Palette.pomegranate),
                            edge: !show ? Palette.deep : (isRight ? Palette.vineEdge : Palette.pomegranateEdge),
                            radius: 26,
                            depth: 8
                        )
                    )
                    .frame(height: Fit.height(96))
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 12) {
                Text(done ? (right ? "Read it." : "It says: \(loc(question?.word.meaning ?? ""))") : "Read the sign, pick the meaning")
                    .font(Typo.display(19))
                    .foregroundStyle(done ? (right ? Palette.vine : Palette.amber) : Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryButton(title: index + 1 < questions.count ? "Next sign" : "See the result", enabled: done, action: next)
            }
        }
    }

    /// A wall sign: pale plate, dark lettering, two fixings.
    private func sign(_ glyph: String, latin: String?) -> some View {
        VStack(spacing: 8) {
            Text(glyph)
                .font(Typo.georgian(54))
                .foregroundStyle(Palette.night)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
            Text(latin ?? " ")
                .font(Typo.display(18))
                .foregroundStyle(Palette.night.opacity(0.7))
        }
        .padding(.horizontal, 26)
        .frame(maxWidth: .infinity)
        .frame(height: Fit.height(170))
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.text))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.skyEdge, lineWidth: 4).padding(8))
        .overlay(alignment: .leading) { Circle().fill(Palette.locked).frame(width: 8, height: 8).padding(.leading, 20) }
        .overlay(alignment: .trailing) { Circle().fill(Palette.locked).frame(width: 8, height: 8).padding(.trailing, 20) }
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.edge).offset(y: 7))
        .padding(.bottom, 7)
        .accessibilityElement()
        .accessibilityLabel("A sign in Georgian")
    }

    private var result: some View {
        let total = max(questions.count, 1)
        let stars = SignRound.stars(correct: correct, of: questions.count)
        return VStack(spacing: 18) {
            Spacer()
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { slot in
                    Image(systemName: slot < stars ? "star.fill" : "star")
                        .font(.system(size: slot == 1 ? 58 : 44, weight: .bold))
                        .foregroundStyle(slot < stars ? Palette.amber : Palette.line)
                        .offset(y: slot == 1 ? -10 : 0)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("\(stars) of 3 stars")
            Text("\(correct) of \(total) signs read")
                .font(Typo.display(30))
                .multilineTextAlignment(.center)
            Text(stars == 3
                 ? "Every sign on \(loc(round.title))."
                 : "Stars come from signs read right. \(SignRoundView.needed(for: stars + 1, of: total)) for the next star.")
                .font(Typo.label(16, weight: .medium))
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
            if bestCombo > 1 {
                Chip(text: "Best run: \(bestCombo) in a row", ink: Palette.pomegranate)
            }
            Spacer()
            if stars < 3 {
                PrimaryButton(title: "Walk it again", fill: Palette.violet, edge: Palette.violetEdge, action: start)
            }
            PrimaryButton(title: "Done") {
                if stars >= ReviewPrompt.minimumSignStars {
                    model.armReview(.signs(stars: stars))
                }
                model.route = .home
            }
        }
    }

    private static func needed(for stars: Int, of total: Int) -> Int {
        (0...total).first { SignRound.stars(correct: $0, of: total) >= stars } ?? total
    }
}
