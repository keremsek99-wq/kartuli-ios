import Foundation

/// The practice step that follows reading in a round. It changes from round to round and from lesson
/// to lesson, so no two lessons in a row drill the same way.
public enum Practice: Hashable, Sendable {
    /// Tap every copy of a letter among look-alikes.
    case find
    /// Build the round's word from loose letters.
    case spell
    /// Pair each letter with its sound.
    case match

    /// Lesson 1 keeps the plain order it was designed with. After that the three kinds take turns.
    public static func kind(lessonID: Int, roundIndex: Int) -> Practice {
        if lessonID <= 1 { return .find }
        return [.spell, .match, .find][(lessonID + roundIndex) % 3]
    }

    /// The word's letters and a couple of others the learner already owns, shuffled.
    public static func spellTiles(for word: Word, owned: [String], extra: Int = 2, seed: UInt64) -> [String] {
        var generator = SplitMix64(seed: seed)
        let letters = word.glyph.map { String($0) }
        let others = owned.filter { !letters.contains($0) }.shuffled(using: &generator).prefix(extra)
        return (letters + others).shuffled(using: &generator)
    }

    /// Letters to pair with their sounds: this round's first, then the lesson's earlier ones, then older ones.
    public static func matchLetters(lesson: Lesson, roundIndex: Int, count: Int = 4, seed: UInt64) -> [Letter] {
        var generator = SplitMix64(seed: seed)
        let rounds = lesson.rounds
        let current = rounds.indices.contains(roundIndex) ? rounds[roundIndex].letters : []
        let earlier = rounds.prefix(max(roundIndex, 0)).flatMap { $0.letters }
        let older = Curriculum.lessons.filter { $0.id < lesson.id }.flatMap { $0.letters }.shuffled(using: &generator)
        var picked: [Letter] = []
        for letter in current + earlier.reversed() + older where picked.count < count {
            if !picked.contains(where: { $0.glyph == letter.glyph || $0.latin == letter.latin }) {
                picked.append(letter)
            }
        }
        return picked
    }
}
