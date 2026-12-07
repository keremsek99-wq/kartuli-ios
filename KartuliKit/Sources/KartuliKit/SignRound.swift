import Foundation

/// A round of ten street signs: a word is shown the way it would hang on a wall, the learner picks what it says.
public struct SignRound: Identifiable, Hashable, Sendable {
    public let id: Int
    public let title: String
    /// The round opens once this lesson is finished and draws on every word up to it.
    public let afterLesson: Int

    public static let all: [SignRound] = [
        SignRound(id: 1, title: "First street", afterLesson: 4),
        SignRound(id: 2, title: "Market street", afterLesson: 8),
        SignRound(id: 3, title: "Old town", afterLesson: 11),
        SignRound(id: 4, title: "New town", afterLesson: 16),
        SignRound(id: 5, title: "City centre", afterLesson: 19),
        SignRound(id: 6, title: "Station", afterLesson: 22),
    ]

    public static func round(_ id: Int) -> SignRound? {
        all.first { $0.id == id }
    }

    public var words: [Word] {
        Curriculum.lessons.filter { $0.id <= afterLesson }.flatMap { $0.words }
    }

    public struct Question: Hashable, Sendable {
        public let word: Word
        public let options: [String]
    }

    /// Up to `count` signs, newest words first in the draw so each round leans on what was learned last.
    public func questions(count: Int = 10, optionCount: Int = 4, seed: UInt64) -> [Question] {
        var generator = SplitMix64(seed: seed)
        var pool: [Word] = []
        for word in words where !pool.contains(where: { $0.glyph == word.glyph }) {
            pool.append(word)
        }
        let recent = Array(pool.suffix(count)).shuffled(using: &generator)
        let older = Array(pool.dropLast(min(count, pool.count))).shuffled(using: &generator)
        let asked = Array((recent + older).prefix(count)).shuffled(using: &generator)
        return asked.map { word in
            var options = [word.meaning]
            for other in pool.shuffled(using: &generator) where options.count < optionCount && !options.contains(other.meaning) {
                options.append(other.meaning)
            }
            return Question(word: word, options: options.shuffled(using: &generator))
        }
    }

    /// Stars come from what was read correctly, nothing else.
    public static func stars(correct: Int, of total: Int) -> Int {
        guard total > 0 else { return 0 }
        if correct >= total { return 3 }
        if correct * 10 >= total * 8 { return 2 }
        if correct * 10 >= total * 6 { return 1 }
        return 0
    }
}
