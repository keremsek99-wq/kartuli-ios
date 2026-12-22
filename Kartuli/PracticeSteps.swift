import SwiftUI
import KartuliKit

// MARK: - Spell

/// Build the word from loose letters. A wrong letter only shakes; nothing is lost.
struct SpellStep: View {
    let word: Word
    let owned: [String]
    let onNext: () -> Void
    @State private var tiles: [String] = []
    @State private var used: [Int] = []
    @State private var wrong: Int?

    private var letters: [String] { word.glyph.map { String($0) } }
    private var done: Bool { !tiles.isEmpty && used.count == letters.count }

    private func tap(_ index: Int) {
        guard !done, !used.contains(index) else { return }
        if tiles[index] == letters[used.count] {
            used.append(index)
            Haptic.good()
            if used.count == letters.count { Speaker.shared.say(word.glyph) }
        } else {
            Haptic.bad()
            wrong = index
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                if wrong == index { wrong = nil }
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Spell it")
                .font(Typo.display(30))
            VStack(spacing: 16) {
                HStack(spacing: 12) {
                    Text(loc: word.meaning)
                        .font(Typo.display(26))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.6)
                    if Speaker.shared.canSpeak {
                        Button {
                            Haptic.tap()
                            Speaker.shared.say(word.glyph)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Palette.night)
                        }
                        .buttonStyle(Press3D(fill: Palette.sky, edge: Palette.skyEdge, radius: 22, depth: 5))
                        .frame(width: 44, height: 49)
                        .accessibilityLabel("Hear the word")
                    }
                }
                HStack(spacing: 6) {
                    ForEach(Array(letters.enumerated()), id: \.offset) { index, letter in
                        let filled = index < used.count
                        Text(filled ? letter : " ")
                            .font(Typo.georgian(letters.count > 7 ? 24 : 32))
                            .foregroundStyle(done ? Palette.vine : Palette.amber)
                            .frame(maxWidth: 46)
                            .frame(height: 52)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Palette.night))
                            .overlay(alignment: .bottom) {
                                Capsule().fill(filled ? Color.clear : Palette.edge).frame(height: 3).padding(.horizontal, 8).padding(.bottom, 8)
                            }
                    }
                }
                Text(done ? word.latin : " ")
                    .font(Typo.display(18))
                    .tracking(1)
                    .foregroundStyle(Palette.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Fit.height(22))
            .padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Palette.cellar))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 17) {
                ForEach(Array(tiles.enumerated()), id: \.offset) { index, glyph in
                    let isUsed = used.contains(index)
                    let isWrong = wrong == index
                    Button {
                        tap(index)
                    } label: {
                        Text(glyph)
                            .font(Typo.georgian(34))
                            .foregroundStyle(isWrong ? Palette.night : Palette.text)
                    }
                    .buttonStyle(
                        Press3D(
                            fill: isWrong ? Palette.pomegranate : Palette.raised,
                            edge: isWrong ? Palette.pomegranateEdge : Palette.deep,
                            radius: 20,
                            depth: 7
                        )
                    )
                    .frame(height: Fit.height(78))
                    .opacity(isUsed ? 0.18 : 1)
                    .disabled(isUsed)
                    .accessibilityLabel("Letter \(glyph)")
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 12) {
                Text(done ? "You wrote \(word.glyph)." : "Tap the letters in order")
                    .font(Typo.display(19))
                    .foregroundStyle(done ? Palette.vine : Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryButton(title: "Next", enabled: done, action: onNext)
            }
        }
        .onAppear {
            if tiles.isEmpty {
                tiles = Practice.spellTiles(for: word, owned: owned, seed: UInt64.random(in: 1...UInt64.max))
            }
        }
    }
}

// MARK: - Match

/// Pair each letter with its sound: pick a letter, then the sound it makes.
struct MatchStep: View {
    var title: LocalizedStringKey = "Match the sounds"
    /// Called once when the step appears, so the letters stay put while it is on screen.
    let letters: () -> [Letter]
    let onNext: () -> Void
    @State private var left: [Letter] = []
    @State private var right: [Letter] = []
    @State private var chosen: String?
    @State private var matched: Set<String> = []
    @State private var wrong: String?

    private var done: Bool { !left.isEmpty && matched.count == left.count }

    private func pick(sound letter: Letter) {
        guard let chosen, !matched.contains(letter.glyph) else { return }
        if chosen == letter.glyph {
            matched.insert(letter.glyph)
            self.chosen = nil
            Haptic.good()
        } else {
            Haptic.bad()
            wrong = letter.glyph
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                if wrong == letter.glyph { wrong = nil }
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Fit.height(18)) {
            HStack {
                // The warm-up title runs to three lines in German: it shrinks with the screen like the tiles.
                Text(title)
                    .font(Typo.display(Fit.height(30)))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Chip(text: "\(matched.count) / \(max(left.count, 1))", ink: Palette.vine)
            }
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: Fit.height(19)) {
                    ForEach(left, id: \.glyph) { letter in
                        let isDone = matched.contains(letter.glyph)
                        let isChosen = chosen == letter.glyph
                        Button {
                            guard !isDone else { return }
                            chosen = letter.glyph
                            Haptic.tap()
                            Speaker.shared.say(letter.glyph)
                        } label: {
                            Text(letter.glyph)
                                .font(Typo.georgian(40))
                                .foregroundStyle(isDone || isChosen ? Palette.night : Palette.text)
                        }
                        .buttonStyle(
                            Press3D(
                                fill: isDone ? Palette.vine : (isChosen ? Palette.amber : Palette.raised),
                                edge: isDone ? Palette.vineEdge : (isChosen ? Palette.amberEdge : Palette.deep),
                                radius: 22,
                                depth: 7
                            )
                        )
                        .frame(height: Fit.height(88))
                        .accessibilityLabel("Letter \(letter.glyph)")
                    }
                }
                VStack(spacing: Fit.height(19)) {
                    ForEach(right, id: \.glyph) { letter in
                        let isDone = matched.contains(letter.glyph)
                        let isWrong = wrong == letter.glyph
                        Button {
                            pick(sound: letter)
                        } label: {
                            Text(letter.latin)
                                .font(Typo.display(26))
                                .foregroundStyle(isDone || isWrong ? Palette.night : Palette.text)
                        }
                        .buttonStyle(
                            Press3D(
                                fill: isDone ? Palette.vine : (isWrong ? Palette.pomegranate : Palette.raised),
                                edge: isDone ? Palette.vineEdge : (isWrong ? Palette.pomegranateEdge : Palette.deep),
                                radius: 22,
                                depth: 7
                            )
                        )
                        .frame(height: Fit.height(88))
                        .accessibilityLabel("Sound \(letter.latin)")
                    }
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 12) {
                Text(done ? "All paired." : (chosen == nil ? "Pick a letter, then its sound" : "Now pick its sound"))
                    .font(Typo.display(19))
                    .foregroundStyle(done ? Palette.vine : Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryButton(title: "Next", enabled: done, action: onNext)
            }
        }
        .onAppear {
            guard left.isEmpty else { return }
            let picked = letters()
            left = picked.shuffled()
            right = picked.shuffled()
        }
    }
}
