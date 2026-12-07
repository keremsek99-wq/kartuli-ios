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
        let day = dayNumber(of: date, in: calendar.timeZone)
        return order[((day % order.count) + order.count) % order.count]
    }

    /// Days since 1 January 1970 for the local date in `timeZone`. Counted by hand: the calendar's
    /// ordinality of a day in its era ignores the time zone on some platforms.
    static func dayNumber(of date: Date, in timeZone: TimeZone) -> Int {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        let parts = local.dateComponents([.year, .month, .day], from: date)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC") ?? timeZone
        let midnight = utc.date(from: parts) ?? date
        return Int((midnight.timeIntervalSince1970 / 86_400).rounded(.down))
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
