import SwiftUI
import KartuliKit

/// Hear a letter, pick it. No lives: a miss shows the right tile and the round moves on.
struct EarStep: View {
    let lesson: Lesson
    let onNext: () -> Void
    @State private var questions: [EarQuestion] = []
    @State private var index = 0
    @State private var picked: String?
    @State private var right = 0

    private var question: EarQuestion? { questions.indices.contains(index) ? questions[index] : nil }

    private func latin(for glyph: String) -> String {
        Curriculum.lessons.flatMap { $0.letters }.first { $0.glyph == glyph }?.latin ?? ""
    }

    private func play() {
        guard let question else { return }
        Speaker.shared.say(question.target)
    }

    private func next() {
        if index + 1 < questions.count {
            index += 1
            picked = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { play() }
        } else {
            onNext()
        }
    }

    var body: some View {
        let done = picked != nil
        let correct = picked == question?.target
        VStack(alignment: .leading, spacing: Fit.height(18)) {
            HStack(spacing: 14) {
                Text("Which one did you hear?")
                    .font(Typo.display(Fit.height(30)))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Chip(text: "\(min(index + 1, max(questions.count, 1))) / \(max(questions.count, 1))", ink: Palette.sky)
            }
            Button {
                Haptic.tap()
                play()
            } label: {
                VStack(spacing: 10) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 44, weight: .bold))
                    Text("Play again")
                        .font(Typo.label(14))
                }
                .foregroundStyle(Palette.night)
            }
            .buttonStyle(Press3D(fill: Palette.sky, edge: Palette.skyEdge, radius: 32, depth: 9))
            .frame(height: Fit.height(150))
            .accessibilityLabel("Play the sound again")

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 2), spacing: Fit.height(21)) {
                ForEach(question?.options ?? [], id: \.self) { option in
                    let isRight = option == question?.target
                    let show = done && (isRight || option == picked)
                    Button {
                        guard picked == nil else { return }
                        picked = option
                        if isRight {
                            right += 1
                            Haptic.good()
                        } else {
                            Haptic.bad()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { play() }
                        }
                    } label: {
                        VStack(spacing: 2) {
                            Text(option)
                                .font(Typo.georgian(Fit.height(54)))
                            Text(done ? latin(for: option) : " ")
                                .font(Typo.display(17))
                        }
                        .foregroundStyle(show ? Palette.night : Palette.text)
                    }
                    .buttonStyle(
                        Press3D(
                            fill: !show ? Palette.raised : (isRight ? Palette.vine : Palette.pomegranate),
                            edge: !show ? Palette.deep : (isRight ? Palette.vineEdge : Palette.pomegranateEdge),
                            radius: 28,
                            depth: 8
                        )
                    )
                    .frame(height: Fit.height(124))
                    .accessibilityLabel("Option \(option)")
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    // A miss gets a thinking jar, never a frown.
                    if done && !correct {
                        Kvi(mood: .think)
                            .frame(width: 44, height: 44)
                    }
                    Text(done ? (correct ? "Good ear." : "It was \(question?.target ?? ""). Listen once more.") : "Tap the letter you hear")
                        .font(Typo.display(19))
                        .foregroundStyle(done ? (correct ? Palette.vine : Palette.amber) : Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                PrimaryButton(title: index + 1 < questions.count ? "Next" : "Keep going", enabled: done, action: next)
            }
        }
        .onAppear {
            guard questions.isEmpty else { return }
            questions = EarQuiz.questions(for: lesson, seed: UInt64.random(in: 1...UInt64.max))
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { play() }
        }
    }
}
