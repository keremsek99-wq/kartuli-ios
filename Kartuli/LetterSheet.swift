import SwiftUI
import KartuliKit

struct LetterPick: Identifiable {
    let glyph: String
    var id: String { glyph }
}

/// One letter up close: its sound, and the words already learned that use it.
struct LetterSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let glyph: String

    private var lessonID: Int? {
        Curriculum.lessons.first { lesson in lesson.letters.contains { $0.glyph == glyph } }?.id
    }

    private var letter: Letter? {
        Curriculum.lessons.flatMap { $0.letters }.first { $0.glyph == glyph }
    }

    /// Words from finished lessons that contain the letter, without repeats.
    private var words: [Word] {
        var seen: Set<String> = []
        return Curriculum.lessons
            .filter { $0.id <= model.saved.completedLessons }
            .flatMap { $0.words }
            .filter { $0.glyph.contains(glyph) && seen.insert($0.glyph).inserted }
    }

    var body: some View {
        let mine = model.ownedLetters.contains(glyph)
        ZStack {
            Palette.night.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    HStack {
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Palette.muted)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Close")
                    }
                    Text(glyph)
                        .font(Typo.georgian(120))
                        .foregroundStyle(mine ? Palette.amber : Palette.locked)
                        .frame(height: 150)
                    if mine, let letter {
                        Text(letter.latin)
                            .font(Typo.display(30))
                        Text(loc: letter.hint)
                            .font(Typo.label(15))
                            .foregroundStyle(Palette.muted)
                            .multilineTextAlignment(.center)
                        if Speaker.shared.canSpeak {
                            Button {
                                Haptic.tap()
                                Speaker.shared.say(glyph)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.system(size: 17, weight: .bold))
                                    Text("აეიოუ".contains(glyph) ? "Hear it" : "Hear it (as \(glyph)ა)")
                                        .font(Typo.display(16))
                                }
                                .foregroundStyle(Palette.night)
                            }
                            .buttonStyle(Press3D(fill: Palette.sky, edge: Palette.skyEdge, radius: 20, depth: 6))
                            .frame(height: 58)
                        }
                        if !words.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("IN WORDS YOU KNOW")
                                    .font(Typo.label(12))
                                    .tracking(1)
                                    .foregroundStyle(Palette.muted)
                                    .padding(.top, 6)
                                ForEach(words.prefix(8), id: \.glyph) { word in
                                    Button {
                                        Haptic.tap()
                                        Speaker.shared.say(word.glyph)
                                    } label: {
                                        HStack(spacing: 10) {
                                            Text(word.glyph)
                                                .font(Typo.georgian(20, weight: 600))
                                                .foregroundStyle(Palette.text)
                                            Text(word.latin)
                                                .font(Typo.label(13))
                                                .foregroundStyle(Palette.muted)
                                            Spacer(minLength: 6)
                                            Text(loc: word.meaning)
                                                .font(Typo.label(14))
                                                .foregroundStyle(Palette.muted)
                                                .lineLimit(1)
                                            Image(systemName: "speaker.wave.2.fill")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundStyle(Palette.sky)
                                        }
                                        .padding(.horizontal, 14)
                                        .frame(height: 50)
                                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.cellar))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    } else {
                        (lessonID.map { Text("Comes in lesson \($0)") } ?? Text("Not harvested yet"))
                            .font(Typo.display(20))
                            .foregroundStyle(Palette.muted)
                    }
                }
                .padding(24)
            }
            .foregroundStyle(Palette.text)
        }
        .onAppear {
            if mine { Speaker.shared.say(glyph) }
        }
    }
}
