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

    /// A reading round for one of the lesson's extra words, so no word reaches the cellar unseen.
    /// The wrong meaning is another word's meaning from the same lesson.
    public static func extraRound(lesson: Lesson, index: Int) -> Round? {
        guard lesson.bonusWords.indices.contains(index) else { return nil }
        let word = lesson.bonusWords[index]
        let others = lesson.words.filter { $0.meaning != word.meaning }
        let wrong = others.isEmpty ? "something else" : others[index % others.count].meaning
        return Round(letters: [], word: word, wrongMeaning: wrong)
    }

    /// Letters from earlier lessons to warm up with. Each lesson takes the letters that have been
    /// warmed up least so far, longest-unseen first, so every letter keeps coming back instead of
    /// being met once and left to the cellar.
    public static func warmupLetters(lessonID: Int, count: Int = 4) -> [Letter] {
        var times: [String: Int] = [:]
        var lastSeen: [String: Int] = [:]
        var result: [Letter] = []
        for lesson in Curriculum.lessons.sorted(by: { $0.id < $1.id }) where lesson.id <= lessonID {
            let earlier = Curriculum.lessons.filter { $0.id < lesson.id }.flatMap { $0.letters }
            var order: [String: Int] = [:]
            for (index, letter) in earlier.enumerated() where order[letter.glyph] == nil { order[letter.glyph] = index }
            let ranked = earlier.sorted { first, second in
                let a = (times[first.glyph] ?? 0, lastSeen[first.glyph] ?? 0, order[first.glyph] ?? 0)
                let b = (times[second.glyph] ?? 0, lastSeen[second.glyph] ?? 0, order[second.glyph] ?? 0)
                return a < b
            }
            var picked: [Letter] = []
            for letter in ranked where picked.count < count {
                if !picked.contains(where: { $0.glyph == letter.glyph || $0.latin == letter.latin }) {
                    picked.append(letter)
                }
            }
            for letter in picked {
                times[letter.glyph, default: 0] += 1
                lastSeen[letter.glyph] = lesson.id
            }
            for letter in lesson.letters { lastSeen[letter.glyph] = lesson.id }
            result = picked
        }
        return result
    }

    /// Meanings to choose from when reading a word: the right one, the hand-picked wrong one, and
    /// meanings of other words the learner has met, so a guess is right one time in four, not one in two.
    /// Lesson 1 keeps two, because its first word is built around a single either-or surprise.
    public static func meaningOptions(for round: Round, lessonID: Int, seed: UInt64) -> [String] {
        var generator = SplitMix64(seed: seed)
        var options = [round.word.meaning, round.wrongMeaning]
        if lessonID > 1 {
            let pool = Curriculum.lessons.filter { $0.id <= lessonID }.flatMap { $0.words }.map { $0.meaning }
            for meaning in pool.shuffled(using: &generator) where options.count < 4 && !options.contains(meaning) {
                options.append(meaning)
            }
        }
        return options.shuffled(using: &generator)
    }
}
