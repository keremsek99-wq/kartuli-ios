import SwiftUI
import UIKit
import CoreText
import KartuliKit

/// The word-of-the-day faces. Compiled into the widget and, for the debug widget gallery, into the app.
enum WordCard {
    static let night = Color(red: 0x15 / 255, green: 0x10 / 255, blue: 0x1A / 255)
    static let cellar = Color(red: 0x21 / 255, green: 0x1A / 255, blue: 0x28 / 255)
    static let raised = Color(red: 0x2C / 255, green: 0x23 / 255, blue: 0x34 / 255)
    static let text = Color(red: 0xF4 / 255, green: 0xEE / 255, blue: 0xF0 / 255)
    static let muted = Color(red: 0xB9 / 255, green: 0xAD / 255, blue: 0xBD / 255)
    static let amber = Color(red: 0xF0 / 255, green: 0xB2 / 255, blue: 0x3E / 255)

    static var background: some View {
        LinearGradient(colors: [cellar, night], startPoint: .top, endPoint: .bottom)
    }

    /// Same variable-font setup as the app: the weight axis is set explicitly.
    private static func font(_ name: String, size: CGFloat, weight: CGFloat) -> Font {
        let variation = UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String)
        let descriptor = UIFontDescriptor(fontAttributes: [.name: name, variation: [2_003_265_652: weight]])
        return Font(UIFont(descriptor: descriptor, size: size) as CTFont)
    }

    static func georgian(_ size: CGFloat, weight: CGFloat = 700) -> Font {
        font("NotoSerifGeorgian-Regular", size: size, weight: weight)
    }

    static func display(_ size: CGFloat, weight: CGFloat = 600) -> Font {
        font("SpaceGrotesk-Light", size: size, weight: weight)
    }

    /// The meaning in the phone's language, from the same tables the app uses.
    static func meaning(_ word: Word) -> String {
        Bundle.main.localizedString(forKey: word.meaning, value: word.meaning, table: nil)
    }
}

struct WordCardTitle: View {
    var body: some View {
        Text("Today's word")
            .font(.system(size: 11, weight: .bold))
            .textCase(.uppercase)
            .tracking(0.6)
            .foregroundStyle(WordCard.amber)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

struct WordSmallFace: View {
    let word: Word

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            WordCardTitle()
            Spacer(minLength: 4)
            Text(verbatim: word.glyph)
                .font(WordCard.georgian(34))
                .foregroundStyle(WordCard.text)
                .lineLimit(1)
                .minimumScaleFactor(0.45)
            Text(verbatim: word.latin)
                .font(WordCard.display(15))
                .foregroundStyle(WordCard.amber)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(verbatim: WordCard.meaning(word))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(WordCard.muted)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct WordMediumFace: View {
    let word: Word

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            WordSmallFace(word: word)
            LetterTiles(letters: DailyWord.letters(of: word))
                .frame(maxWidth: .infinity)
        }
    }
}

/// The word spelled out: each letter over its sound, five to a row.
struct LetterTiles: View {
    let letters: [Letter]

    var body: some View {
        let rows = stride(from: 0, to: letters.count, by: 5).map { Array(letters[$0..<min($0 + 5, letters.count)]) }
        VStack(spacing: 6) {
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(rows[row].indices, id: \.self) { index in
                        let letter = rows[row][index]
                        VStack(spacing: 1) {
                            Text(verbatim: letter.glyph)
                                .font(WordCard.georgian(18))
                                .foregroundStyle(WordCard.text)
                            Text(verbatim: letter.latin)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(WordCard.muted)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        .frame(width: 28, height: 40)
                        .background(WordCard.raised, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                }
            }
        }
    }
}

/// Lock screen, rectangular: the word, then its sound and meaning.
struct WordRectangularFace: View {
    let word: Word

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: word.glyph)
                .font(WordCard.georgian(22))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(verbatim: "\(word.latin) · \(WordCard.meaning(word))")
                .font(.system(size: 13, weight: .medium))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Lock screen, one line above the clock.
struct WordInlineFace: View {
    let word: Word

    var body: some View {
        Text(verbatim: "\(word.glyph) · \(word.latin)")
    }
}
