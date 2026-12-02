import Foundation

/// One listening question: a letter is played, the learner picks it from the options.
public struct EarQuestion: Hashable, Sendable {
    public let target: String
    public let options: [String]

    public init(target: String, options: [String]) {
        self.target = target
        self.options = options
    }
}

/// Builds the listening round at the end of a lesson from letters the learner already owns.
public enum EarQuiz {
    /// Letters that are easy to mix up by ear. When both are owned, one is offered against the other.
    public static let soundAlikes: [[String]] = [
        ["კ", "ქ"], ["პ", "ფ"], ["ტ", "თ"], ["წ", "ც"], ["ჭ", "ჩ"], ["ყ", "ხ", "ღ"], ["ძ", "ზ"], ["ჯ", "ჟ"],
    ]

    public static func partners(of glyph: String) -> [String] {
        soundAlikes.filter { $0.contains(glyph) }.flatMap { $0 }.filter { $0 != glyph }
    }

    /// `count` questions with `optionCount` options each (fewer when the learner owns fewer letters).
    /// This lesson's letters are asked first; earlier letters fill the rest.
    public static func questions(for lesson: Lesson, count: Int = 3, optionCount: Int = 4, seed: UInt64) -> [EarQuestion] {
        var generator = SplitMix64(seed: seed)
        let owned = Curriculum.lettersOwned(afterLessons: lesson.id)
        let fresh = lesson.letters.map { $0.glyph }
        let older = owned.filter { !fresh.contains($0) }
        let targets = Array((fresh.shuffled(using: &generator) + older.shuffled(using: &generator)).prefix(count))
        return targets.map { target in
            var options = [target]
            let candidates = partners(of: target).filter { owned.contains($0) }
                + fresh.shuffled(using: &generator)
                + older.shuffled(using: &generator)
            for candidate in candidates where options.count < optionCount && !options.contains(candidate) {
                options.append(candidate)
            }
            return EarQuestion(target: target, options: options.shuffled(using: &generator))
        }
    }
}

/// Small seeded generator so a question set can be reproduced in tests.
public struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
