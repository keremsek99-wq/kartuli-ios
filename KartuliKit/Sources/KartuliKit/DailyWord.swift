import Foundation

/// The word the home-screen widget shows: one per calendar day, drawn from every word in the course.
public enum DailyWord {
    /// Every course word once, in a fixed shuffled order so consecutive days do not walk lesson by lesson.
    public static let order: [Word] = {
        var seen = Set<String>()
        var words: [Word] = []
        for word in Curriculum.lessons.flatMap({ $0.words }) where seen.insert(word.glyph).inserted {
            words.append(word)
        }
        var generator = SplitMix64(seed: 0x6B61_7274_756C_69)
        return words.shuffled(using: &generator)
    }()

    /// The same word all day in the given calendar's time zone, and the next one after midnight.
    public static func word(for date: Date, calendar: Calendar = .current) -> Word {
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return order[((day % order.count) + order.count) % order.count]
    }

    private static let lettersByGlyph: [String: Letter] = {
        var map: [String: Letter] = [:]
        for letter in Curriculum.lessons.flatMap({ $0.letters }) where map[letter.glyph] == nil {
            map[letter.glyph] = letter
        }
        return map
    }()

    /// The word letter by letter, each with its sound, for the larger widget.
    public static func letters(of word: Word) -> [Letter] {
        word.glyph.compactMap { lettersByGlyph[String($0)] }
    }
}
