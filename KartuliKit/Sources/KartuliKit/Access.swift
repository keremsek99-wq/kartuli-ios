import Foundation

/// What is free and what belongs to the one-time purchase.
///
/// Free: the first three lessons (ten letters, twelve words), their jars, and the first sentence unit.
/// Enough to read real words, light up part of your name and see how the cellar works.
/// Everything else is unlocked together by one purchase: the other lessons, the other sentence units,
/// every sign round and every conversation.
public enum Access {
    public static let productID = "com.keremsekerci.kartuli.full"
    public static let freeLessons = 3
    public static let freePhraseUnits = 1

    public static func isFree(lessonID: Int) -> Bool { lessonID <= freeLessons }
    public static func isFree(phraseUnitID: Int) -> Bool { phraseUnitID <= freePhraseUnits }
    public static func isFree(signRoundID: Int) -> Bool { false }
    public static func isFree(conversationID: Int) -> Bool { false }

    /// What the purchase adds, counted from the content itself so the paywall never overstates it.
    public struct Offer: Equatable, Sendable {
        public let letters: Int
        public let words: Int
        public let sentences: Int
        public let signRounds: Int
        public let lessons: Int
    }

    public static var offer: Offer {
        let paid = Curriculum.lessons.filter { !isFree(lessonID: $0.id) }
        return Offer(
            letters: paid.reduce(0) { $0 + $1.letters.count },
            words: paid.reduce(0) { $0 + $1.words.count },
            sentences: Phrasebook.units.filter { !isFree(phraseUnitID: $0.id) }.reduce(0) { $0 + $1.phrases.count },
            signRounds: SignRound.all.count,
            lessons: paid.count
        )
    }
}
