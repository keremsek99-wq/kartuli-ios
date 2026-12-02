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
        ),
        Lesson(
            id: 5,
            rounds: [
                Round(
                    letters: [Letter("კ", "k’", "sharp k, no puff of air")],
                    word: Word("კი", "k’i", "yes"),
                    wrongMeaning: "no",
                    findTarget: "კ",
                    findRow: "კპკვკფკუკდკხ"
                ),
                Round(
                    letters: [Letter("ქ", "k", "breathy, as in key")],
                    word: Word("ქალაქი", "kalaki", "city"),
                    wrongMeaning: "village",
                    findTarget: "ქ",
                    findRow: "ქჟქძქგქრქწქშ"
                )
            ],
            bonusWords: [Word("კარი", "k’ari", "door"), Word("ქარი", "kari", "wind")]
        ),
        Lesson(
            id: 6,
            rounds: [
                Round(
                    letters: [Letter("გ", "g", "as in go"), Letter("ვ", "v", "as in vine")],
                    word: Word("გვარი", "gvari", "surname"),
                    wrongMeaning: "first name",
                    findTarget: "გ",
                    findRow: "გბგვგშგნგდგზ"
                ),
                Round(
                    letters: [Letter("თ", "t", "breathy, as in top")],
                    word: Word("თბილისი", "tbilisi", "Tbilisi, the capital"),
                    wrongMeaning: "Georgia, the country",
                    findTarget: "თ",
                    findRow: "თოთდთფთმთღთი"
                )
            ],
            bonusWords: [
                Word("საქართველო", "sakartvelo", "Georgia"),
                Word("გოგო", "gogo", "girl"),
                Word("ვარდი", "vardi", "rose")
            ]
        ),
        Lesson(
            id: 7,
            rounds: [
                Round(
                    letters: [Letter("პ", "p’", "sharp p, no puff of air")],
                    word: Word("პური", "p’uri", "bread"),
                    wrongMeaning: "water",
                    findTarget: "პ",
                    findRow: "პკპვპბპეპჰპუ"
                ),
                Round(
                    letters: [Letter("ფ", "p", "breathy, as in pot"), Letter("ტ", "t’", "sharp t, no puff of air")],
                    word: Word("ფოტო", "pot’o", "photo"),
                    wrongMeaning: "letter",
                    findTarget: "ტ",
                    findRow: "ტშტუტბტცტლტო"
                )
            ],
            bonusWords: [
                Word("ფული", "puli", "money"),
                Word("ტაქსი", "t’aksi", "taxi"),
                Word("კაფე", "k’ape", "café")
            ]
        ),
        Lesson(
            id: 8,
            rounds: [
                Round(
                    letters: [Letter("ზ", "z", "as in zoo"), Letter("ხ", "kh", "as in Scottish loch")],
                    word: Word("ხაზი", "khazi", "line"),
                    wrongMeaning: "circle",
                    findTarget: "ხ",
                    findRow: "ხძხსხზხბხკხნ"
                ),
                Round(
                    letters: [Letter("ყ", "q’", "a k from deep in the throat")],
                    word: Word("ყავა", "q’ava", "coffee"),
                    wrongMeaning: "tea",
                    findTarget: "ყ",
                    findRow: "ყკყვყჟყუყცყპ"
                )
            ],
            bonusWords: [
                Word("ხო", "kho", "yeah"),
                Word("ხილი", "khili", "fruit"),
                Word("ყველი", "q’veli", "cheese"),
                Word("ზამთარი", "zamtari", "winter")
            ]
        ),
        Lesson(
            id: 9,
            rounds: [
                Round(
                    letters: [Letter("ღ", "gh", "a gargled g, like a French r")],
                    word: Word("ღვინო", "ghvino", "wine"),
                    wrongMeaning: "beer",
                    findTarget: "ღ",
                    findRow: "ღდღლღფღოღრღთ"
                ),
                Round(
                    letters: [Letter("შ", "sh", "as in ship"), Letter("ჩ", "ch", "breathy, as in chip")],
                    word: Word("ჩაშუშული", "chashushuli", "a meat stew"),
                    wrongMeaning: "a soup",
                    findTarget: "ჩ",
                    findRow: "ჩჰჩჭჩბჩგჩზჩე"
                )
            ],
            bonusWords: [
                Word("შაქარი", "shakari", "sugar"),
                Word("ზღვა", "zghva", "sea"),
                Word("ჩაი", "chai", "tea")
            ]
        ),
        Lesson(
            id: 10,
            rounds: [
                Round(
                    letters: [Letter("ც", "ts", "as in cats")],
                    word: Word("ცა", "tsa", "sky"),
                    wrongMeaning: "sea",
                    findTarget: "ც",
                    findRow: "ცჟცვცძცპცეცგ"
                ),
                Round(
                    letters: [Letter("ძ", "dz", "as in kids")],
                    word: Word("ძმა", "dzma", "brother"),
                    wrongMeaning: "sister",
                    findTarget: "ძ",
                    findRow: "ძმძშძხძბძრძა"
                ),
                Round(
                    letters: [Letter("წ", "ts’", "sharp ts, no puff of air")],
                    word: Word("წყალი", "ts’q’ali", "water"),
                    wrongMeaning: "wine",
                    findTarget: "წ",
                    findRow: "წშწნწჩწმწრწძ"
                )
            ],
            bonusWords: [
                Word("ძაღლი", "dzaghli", "dog"),
                Word("კაცი", "k’atsi", "man"),
                Word("წელი", "ts’eli", "year")
            ]
        ),
        Lesson(
            id: 11,
            rounds: [
                Round(
                    letters: [Letter("ჭ", "ch’", "sharp ch, no puff of air")],
                    word: Word("ჭიქა", "ch’ika", "a glass"),
                    wrongMeaning: "a plate",
                    findTarget: "ჭ",
                    findRow: "ჭქჭჩჭჰჭტჭკჭგ"
                ),
                Round(
                    letters: [Letter("ჯ", "j", "as in jam")],
                    word: Word("გამარჯობა", "gamarjoba", "hello"),
                    wrongMeaning: "goodbye",
                    findTarget: "ჯ",
                    findRow: "ჯხჯკჯჟჯქჯგჯყ"
                ),
                Round(
                    letters: [Letter("ჟ", "zh", "as in measure")],
                    word: Word("ჟურნალი", "zhurnali", "magazine"),
                    wrongMeaning: "newspaper"
                ),
                Round(
                    letters: [Letter("ჰ", "h", "as in hat")],
                    word: Word("ჰაერი", "haeri", "air"),
                    wrongMeaning: "fire"
                )
            ],
            bonusWords: [
                Word("ხაჭაპური", "khach’ap’uri", "cheese bread"),
                Word("გაუმარჯოს", "gaumarjos", "cheers"),
                Word("ქართული", "kartuli", "Georgian")
            ]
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
