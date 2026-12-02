import Foundation

public struct Letter: Hashable, Codable, Sendable {
    public let glyph: String
    public let latin: String
    public let hint: String

    public init(_ glyph: String, _ latin: String, _ hint: String) {
        self.glyph = glyph
        self.latin = latin
        self.hint = hint
    }
}

public struct Word: Hashable, Codable, Sendable {
    public let glyph: String
    public let latin: String
    public let meaning: String

    public init(_ glyph: String, _ latin: String, _ meaning: String) {
        self.glyph = glyph
        self.latin = latin
        self.meaning = meaning
    }
}

/// One teaching beat: meet up to two letters, read one real word, pick its meaning, spot a letter among look-alikes.
public struct Round: Sendable {
    public let letters: [Letter]
    public let word: Word
    public let wrongMeaning: String
    public let findTarget: String?
    public let findRow: [String]

    public init(letters: [Letter], word: Word, wrongMeaning: String, findTarget: String? = nil, findRow: String = "") {
        self.letters = letters
        self.word = word
        self.wrongMeaning = wrongMeaning
        self.findTarget = findTarget
        self.findRow = findRow.map { String($0) }
    }
}

public struct Lesson: Sendable, Identifiable {
    public let id: Int
    public let rounds: [Round]
    public let bonusWords: [Word]

    public var letters: [Letter] { rounds.flatMap { $0.letters } }
    public var words: [Word] { rounds.map { $0.word } + bonusWords }
    public var traceLetter: Letter? { letters.first }
}

public enum Curriculum {
    /// Most useful first, not alphabetical: real words are readable from lesson 1.
    public static let teachingOrder: [String] = "ამდეისორლნბუკქგვთპფტზხყღშჩცძწჭჯჟჰ".map { String($0) }

    public static let lessons: [Lesson] = [
        Lesson(
            id: 1,
            rounds: [
                Round(
                    letters: [Letter("ა", "a", "as in father"), Letter("მ", "m", "as in moon")],
                    word: Word("მამა", "mama", "father"),
                    wrongMeaning: "mother",
                    findTarget: "მ",
                    findRow: "ძამნმოხმაშმა"
                ),
                Round(
                    letters: [Letter("დ", "d", "as in door"), Letter("ე", "e", "as in bed")],
                    word: Word("დედა", "deda", "mother"),
                    wrongMeaning: "father",
                    findTarget: "დ",
                    findRow: "ლდოდფდრბდღდრ"
                )
            ],
            bonusWords: [Word("მე", "me", "I, me"), Word("და", "da", "and")]
        ),
        Lesson(
            id: 2,
            rounds: [
                Round(
                    letters: [Letter("ი", "i", "as in machine"), Letter("ს", "s", "as in sun")],
                    word: Word("ის", "is", "he, she, it"),
                    wrongMeaning: "I, me",
                    findTarget: "ს",
                    findRow: "სხსძსაშსმსეწ"
                ),
                Round(
                    letters: [Letter("ო", "o", "as in more")],
                    word: Word("მოდა", "moda", "fashion"),
                    wrongMeaning: "mother",
                    findTarget: "ო",
                    findRow: "ოდოთოცომოდაო"
                )
            ],
            bonusWords: [Word("სად", "sad", "where"), Word("დიდი", "didi", "big")]
        ),
        Lesson(
            id: 3,
            rounds: [
                Round(
                    letters: [Letter("რ", "r", "rolled, as in Spanish pero"), Letter("ლ", "l", "as in lamp")],
                    word: Word("ლარი", "lari", "lari, Georgian money"),
                    wrongMeaning: "wine",
                    findTarget: "რ",
                    findRow: "რღრძრნრჩრდრი"
                ),
                Round(
                    letters: [Letter("ნ", "n", "as in no")],
                    word: Word("ნელა", "nela", "slowly"),
                    wrongMeaning: "quickly",
                    findTarget: "ნ",
                    findRow: "ნხნმნგნძნანე"
                )
            ],
            bonusWords: [Word("არა", "ara", "no"), Word("რა", "ra", "what")]
        ),
        Lesson(
            id: 4,
            rounds: [
                Round(
                    letters: [Letter("ბ", "b", "as in bed"), Letter("უ", "u", "as in moon")],
                    word: Word("ბაბუა", "babua", "grandfather"),
                    wrongMeaning: "grandmother",
                    findTarget: "ბ",
                    findRow: "ბგბდბზბხბლბო"
                ),
                Round(
                    letters: [],
                    word: Word("მადლობა", "madloba", "thank you"),
                    wrongMeaning: "goodbye"
                )
            ],
            bonusWords: [Word("ბებია", "bebia", "grandmother")]
        )
    ]

    public static func lesson(_ id: Int) -> Lesson? {
        lessons.first { $0.id == id }
    }

    /// Letters a learner owns after finishing lessons 1...count.
    public static func lettersOwned(afterLessons count: Int) -> [String] {
        lessons.filter { $0.id <= count }.flatMap { $0.letters.map { $0.glyph } }
    }
}
