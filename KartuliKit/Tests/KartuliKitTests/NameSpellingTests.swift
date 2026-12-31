import XCTest
@testable import KartuliKit

final class NameSpellingTests: XCTestCase {
    private func spelled(_ name: String, _ picks: [String] = [], language: String? = "en") -> String? {
        var spelling = NameSpelling(name, language: language)
        XCTAssertEqual(spelling.questions.count, picks.count, "questions in \(name)")
        for (part, pick) in zip(spelling.questions, picks) {
            guard let option = spelling.parts[part].options.firstIndex(of: pick) else {
                XCTFail("\(pick) is not offered for \(spelling.parts[part].source) in \(name)")
                return nil
            }
            spelling.pick(option, for: part)
        }
        XCTAssertTrue(spelling.isComplete, name)
        return spelling.text
    }

    func testPlainNamesNeedNoChoice() {
        for (name, georgian) in ["Nino": "ნინო", "Maria": "მარია", "Anna": "ანა", "David": "დავიდ", "Kerem": "კერემ", "Şule": "შულე"] {
            XCTAssertEqual(spelled(name), georgian, name)
        }
        XCTAssertEqual(spelled("Kerem", language: "tr"), "ქერემ")
        XCTAssertEqual(spelled("Ирина", language: "ru"), "ირინა")
    }

    func testEveryAmbiguousLetterAndPairIsAsked() {
        for source in ["c", "j", "q", "w", "x", "ch", "sh", "kh", "ts", "dz", "gh"] {
            for name in [source + "a", "a" + source, source.uppercased() + "o"] {
                let spelling = NameSpelling(name, language: "en")
                XCTAssertEqual(spelling.questions.count, 1, name)
                XCTAssertEqual(spelling.questions.first.map { spelling.parts[$0].source }, source, name)
                XCTAssertFalse(spelling.isComplete, "\(name) must wait for a choice")
            }
            XCTAssertGreaterThan(NameSpelling.ambiguous.first { $0.source == source }?.options.count ?? 0, 1, source)
        }
    }

    func testChoicesSpellTheName() {
        XCTAssertEqual(spelled("Alex", ["ქს"]), "ალექს")
        XCTAssertEqual(spelled("Charlotte", ["შ"]), "შარლოტე")
        XCTAssertEqual(spelled("Michael", ["კ"]), "მიკაელ")
        XCTAssertEqual(spelled("William", ["უ"]), "უილიამ")
        XCTAssertEqual(spelled("Jack", ["ჯ", "კ"]), "ჯაკ")
        XCTAssertEqual(spelled("Cecilia", ["ს", "ს"]), "სესილია")
        XCTAssertEqual(spelled("Quinn", ["კვ"]), "კვინ")
        XCTAssertEqual(spelled("Rebecca", ["კ"]), "რებეკა")
        XCTAssertEqual(spelled("Hugh", [""]), "ჰუ")
        XCTAssertEqual(spelled("Schmidt", ["შ"]), "შმიდტ")
        XCTAssertEqual(spelled("Tsotne", ["ც"]), "ცოტნე")
        XCTAssertEqual(spelled("Khatia", ["ხ"]), "ხატია")
        XCTAssertEqual(spelled("Matthias", ["თ"]), "მათიას")
        XCTAssertEqual(spelled("Jacques", ["ჟ", "კ"]), "ჟაკეს")
        XCTAssertEqual(spelled("Fritz", ["ც"]), "ფრიც")
    }

    func testTheDeviceLanguageOnlyOrdersTheOptions() {
        func first(_ name: String, _ language: String) -> String? { NameSpelling(name, language: language).parts.first?.options.first }
        XCTAssertEqual(first("Cem", "tr"), "ჯ")
        XCTAssertEqual(first("Cem", "en"), "ს")
        XCTAssertEqual(first("Cara", "en"), "კ")
        XCTAssertEqual(first("Juan", "es"), "ხ")
        XCTAssertEqual(first("Jonas", "de"), "ი")
        XCTAssertNil(NameSpelling("Cem", language: "tr").parts[0].picked)
        XCTAssertEqual(Set(NameSpelling("Cem", language: "tr").parts[0].options), Set(NameSpelling("Cem", language: "en").parts[0].options))
    }

    func testWordsAreKeptApart() {
        XCTAssertEqual(NameSpelling("Anna-Maria", language: "en").words, [["ა", "ნ", "ა"], ["მ", "ა", "რ", "ი", "ა"]])
        XCTAssertEqual(spelled("  Anna   Maria "), "ანა მარია")
        XCTAssertFalse(NameSpelling("  ", language: "en").isComplete)
        XCTAssertFalse(NameSpelling("123 !", language: "en").isComplete)
        XCTAssertFalse(NameSpelling("gh", language: "en").isComplete)
    }

    func testPicksSurviveFurtherTypingAndGoWhenTheLetterChanges() {
        var spelling = NameSpelling("Ca", language: "en")
        spelling.pick(1, for: 0)
        XCTAssertEqual(NameSpelling("Car", language: "en", keeping: spelling).text, "ქარ")
        // c became ch: that is a new question.
        XCTAssertNil(NameSpelling("Cha", language: "en", keeping: spelling).parts[0].picked)
    }

    func testALetterWithLookAlikesCanBeSwitched() {
        var spelling = NameSpelling("Kato", language: "en")
        spelling.cycle(0)
        XCTAssertEqual(spelling.text, "ქატო")
        spelling.cycle(1) // ა has no look-alike
        XCTAssertEqual(spelling.text, "ქატო")
        // An open choice is not something to cycle through.
        var open = NameSpelling("Ca", language: "en")
        open.cycle(0)
        XCTAssertNil(open.parts[0].picked)
    }

    func testEveryLetterThatCanAppearHasANameAndASound() {
        XCTAssertEqual(LetterNames.all.count, 33)
        XCTAssertEqual(Set(LetterNames.all.keys), Set(LetterNames.letters.keys))
        for option in NameSpelling.ambiguous.flatMap(\.options) {
            for glyph in option { XCTAssertNotNil(LetterNames.all[String(glyph)], String(glyph)) }
        }
        XCTAssertEqual(LetterNames.sound(of: "ქს"), "ks")
    }
}
