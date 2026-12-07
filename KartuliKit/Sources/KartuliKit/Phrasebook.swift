import Foundation

/// A short sentence the learner completes by supplying one word.
public struct Phrase: Hashable, Sendable {
    /// The whole sentence as it is spoken and recorded.
    public let glyph: String
    public let latin: String
    public let meaning: String
    /// The word the learner has to supply.
    public let gap: String
    /// Other words offered for the gap.
    public let wrong: [String]
    /// The learner's own name is appended when the sentence is shown.
    public let endsWithName: Bool

    public init(_ glyph: String, _ latin: String, _ meaning: String, gap: String, wrong: [String], endsWithName: Bool = false) {
        self.glyph = glyph
        self.latin = latin
        self.meaning = meaning
        self.gap = gap
        self.wrong = wrong
        self.endsWithName = endsWithName
    }

    public struct Part: Hashable, Sendable {
        public let text: String
        public let trailing: String
        public let isGap: Bool
    }

    /// The sentence split into words, punctuation kept apart so the gap can be matched.
    public var parts: [Part] {
        var used = false
        return glyph.split(separator: " ").map { piece in
            var word = String(piece)
            var trailing = ""
            while let last = word.last, "?,.!".contains(last) {
                trailing = String(last) + trailing
                word.removeLast()
            }
            let isGap = !used && word == gap
            if isGap { used = true }
            return Part(text: word, trailing: trailing, isGap: isGap)
        }
    }
}

/// A handful of sentences built on one frame, opened once the letters they need are owned.
public struct PhraseUnit: Identifiable, Sendable {
    public let id: Int
    public let title: String
    public let frame: String
    public let frameLatin: String
    public let unlockAfterLesson: Int
    public let phrases: [Phrase]
}

public enum Phrasebook {
    public static let units: [PhraseUnit] = [
        PhraseUnit(
            id: 1, title: "This is…", frame: "ეს არის …", frameLatin: "es aris", unlockAfterLesson: 3,
            phrases: [
                Phrase("ეს რა არის?", "es ra aris?", "What is this?", gap: "რა", wrong: ["სად", "არა"]),
                Phrase("ეს არის ლარი", "es aris lari", "This is a lari", gap: "ლარი", wrong: ["მამა", "მოდა"]),
                Phrase("ეს არის მამა", "es aris mama", "This is father", gap: "მამა", wrong: ["დედა", "ლარი"]),
                Phrase("ეს არის დედა", "es aris deda", "This is mother", gap: "არის", wrong: ["არა", "სად"]),
            ]
        ),
        PhraseUnit(
            id: 2, title: "Where is…?", frame: "სად არის …?", frameLatin: "sad aris", unlockAfterLesson: 5,
            phrases: [
                Phrase("სად არის კარი?", "sad aris k’ari?", "Where is the door?", gap: "სად", wrong: ["რა", "ეს"]),
                Phrase("კარი აქ არის", "k’ari ak aris", "The door is here", gap: "აქ", wrong: ["იქ", "არა"]),
                Phrase("სად არის ბებია?", "sad aris bebia?", "Where is grandma?", gap: "ბებია", wrong: ["ბაბუა", "კარი"]),
                Phrase("ბებია იქ არის", "bebia ik aris", "Grandma is there", gap: "იქ", wrong: ["აქ", "კი"]),
            ]
        ),
        PhraseUnit(
            id: 3, title: "I am…", frame: "მე … ვარ", frameLatin: "me … var", unlockAfterLesson: 6,
            phrases: [
                Phrase("მე მქვია", "me mkvia", "My name is", gap: "მქვია", wrong: ["ვარ", "არის"], endsWithName: true),
                Phrase("მე აქ ვარ", "me ak var", "I am here", gap: "ვარ", wrong: ["არის", "მქვია"]),
                Phrase("ეს არის თბილისი", "es aris tbilisi", "This is Tbilisi", gap: "თბილისი", wrong: ["ქალაქი", "საქართველო"]),
            ]
        ),
        PhraseUnit(
            id: 4, title: "I want…", frame: "… მინდა", frameLatin: "minda", unlockAfterLesson: 8,
            phrases: [
                Phrase("ყავა მინდა", "q’ava minda", "I want coffee", gap: "მინდა", wrong: ["არის", "ვარ"]),
                Phrase("პური მინდა", "p’uri minda", "I want bread", gap: "პური", wrong: ["ყველი", "ხილი"]),
                Phrase("ტაქსი მინდა", "t’aksi minda", "I want a taxi", gap: "ტაქსი", wrong: ["კაფე", "ფული"]),
                Phrase("ყავა არ მინდა", "q’ava ar minda", "I don't want coffee", gap: "არ", wrong: ["აქ", "კი"]),
            ]
        ),
        PhraseUnit(
            id: 5, title: "Do you want…?", frame: "… გინდა?", frameLatin: "ginda", unlockAfterLesson: 10,
            phrases: [
                Phrase("ჩაი გინდა?", "chai ginda?", "Do you want tea?", gap: "გინდა", wrong: ["მინდა", "არის"]),
                Phrase("კი, მინდა", "k’i, minda", "Yes, I do", gap: "კი", wrong: ["არა", "არ"]),
                Phrase("წყალი მინდა", "ts’q’ali minda", "I want water", gap: "წყალი", wrong: ["ღვინო", "ჩაი"]),
                Phrase("ღვინო არ მინდა, მადლობა", "ghvino ar minda, madloba", "No wine for me, thanks", gap: "მადლობა", wrong: ["გინდა", "კი"]),
            ]
        ),
        PhraseUnit(
            id: 6, title: "Left or right?", frame: "… არის", frameLatin: "aris", unlockAfterLesson: 18,
            phrases: [
                Phrase("სად არის მეტრო?", "sad aris met’ro?", "Where is the metro?", gap: "მეტრო", wrong: ["ბაზარი", "ქუჩა"]),
                Phrase("მეტრო მარცხნივ არის", "met’ro martskhniv aris", "The metro is on the left", gap: "მარცხნივ", wrong: ["მარჯვნივ", "შორს"]),
                Phrase("სასტუმრო მარჯვნივ არის", "sast’umro marjvniv aris", "The hotel is on the right", gap: "მარჯვნივ", wrong: ["მარცხნივ", "ახლოს"]),
                Phrase("ბაზარი შორს არის?", "bazari shors aris?", "Is the market far?", gap: "შორს", wrong: ["ახლოს", "აქ"]),
                Phrase("არა, ახლოს არის", "ara, akhlos aris", "No, it is near", gap: "ახლოს", wrong: ["შორს", "იქ"]),
            ]
        ),
        PhraseUnit(
            id: 7, title: "How much?", frame: "რა ღირს …?", frameLatin: "ra ghirs", unlockAfterLesson: 19,
            phrases: [
                Phrase("რა ღირს?", "ra ghirs?", "How much is it?", gap: "ღირს", wrong: ["არის", "მინდა"]),
                Phrase("რა ღირს ყავა?", "ra ghirs q’ava?", "How much is the coffee?", gap: "ყავა", wrong: ["ჩაი", "ღვინო"]),
                Phrase("ეს ძვირია", "es dzviria", "This is expensive", gap: "ძვირია", wrong: ["იაფია", "კარგია"]),
                Phrase("ეს იაფია", "es iapia", "This is cheap", gap: "იაფია", wrong: ["ძვირია", "დიდია"]),
            ]
        ),
        PhraseUnit(
            id: 8, title: "I need…", frame: "… მჭირდება", frameLatin: "mch’irdeba", unlockAfterLesson: 20,
            phrases: [
                Phrase("ბილეთი მჭირდება", "bileti mch’irdeba", "I need a ticket", gap: "მჭირდება", wrong: ["არის", "ვარ"]),
                Phrase("ტაქსი მჭირდება", "t’aksi mch’irdeba", "I need a taxi", gap: "ტაქსი", wrong: ["ავტობუსი", "მატარებელი"]),
                Phrase("სად არის სადგური?", "sad aris sadguri?", "Where is the station?", gap: "სადგური", wrong: ["აეროპორტი", "ბაზარი"]),
                Phrase("აეროპორტი შორს არის?", "aerop’ort’i shors aris?", "Is the airport far?", gap: "აეროპორტი", wrong: ["სადგური", "მეტრო"]),
            ]
        ),
        PhraseUnit(
            id: 9, title: "Who? When?", frame: "როდის არის …?", frameLatin: "rodis aris", unlockAfterLesson: 22,
            phrases: [
                Phrase("როდის არის მატარებელი?", "rodis aris mat’arebeli?", "When is the train?", gap: "როდის", wrong: ["ვინ", "რატომ"]),
                Phrase("ვინ არის ეს?", "vin aris es?", "Who is this?", gap: "ვინ", wrong: ["როდის", "რომელი"]),
                Phrase("რა გქვია?", "ra gkvia?", "What is your name?", gap: "გქვია", wrong: ["მქვია", "ვარ"]),
                Phrase("ეს ჩემი მეგობარია", "es chemi megobaria", "This is my friend", gap: "მეგობარია", wrong: ["ექიმია", "ბავშვია"]),
            ]
        ),
    ]

    public static func unit(_ id: Int) -> PhraseUnit? {
        units.first { $0.id == id }
    }

    public static func jarID(for unit: PhraseUnit) -> String { "phrases-\(unit.id)" }

    /// The unit's sentences sealed to rest like a lesson's words: recalled whole, with no hints, when the jar is opened.
    public static func jar(for unit: PhraseUnit, sealedAt: Date) -> Jar {
        Jar(
            id: jarID(for: unit),
            label: unit.frame,
            words: unit.phrases.map { Word($0.glyph, $0.latin, $0.endsWithName ? $0.meaning + "…" : $0.meaning) },
            sealedAt: sealedAt
        )
    }
}
