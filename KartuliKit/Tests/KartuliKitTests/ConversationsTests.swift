import XCTest
@testable import KartuliKit

final class ConversationsTests: XCTestCase {
    func testNinetySixLinesInFiveConversations() {
        XCTAssertEqual(Conversations.all.map { $0.id }, Array(1...5))
        XCTAssertEqual(Conversations.all.map { $0.lines.count }, [24, 24, 8, 16, 24])
        XCTAssertEqual(Conversations.all.flatMap { $0.lines.map { $0.number } }, Array(1...96))
    }

    func testVoicesTakeTurnsWithEkaFirst() {
        for conversation in Conversations.all {
            for (index, line) in conversation.lines.enumerated() {
                XCTAssertEqual(line.voice, index % 2 == 0 ? .eka : .giorgi, "line \(line.number)")
            }
        }
    }

    func testEveryLineIsReadableWhenItsConversationOpens() {
        for conversation in Conversations.all {
            let owned = Set(Curriculum.lettersOwned(afterLessons: conversation.unlockAfterLesson))
            for line in conversation.lines {
                for character in line.glyph where character.unicodeScalars.allSatisfy({ (0x10D0...0x10FF).contains($0.value) }) {
                    XCTAssertTrue(owned.contains(String(character)), "line \(line.number) uses \(character) before it is taught")
                }
            }
        }
    }

    func testConversationsOpenAfterTheAlphabetOneAfterAnother() {
        XCTAssertEqual(Curriculum.lettersOwned(afterLessons: 11), Curriculum.teachingOrder)
        XCTAssertTrue(Conversations.all.allSatisfy { $0.unlockAfterLesson == 11 })
        let first = Conversations.all[0]
        let second = Conversations.all[1]
        XCTAssertFalse(Conversations.isOpen(first, completedLessons: 10, done: []))
        XCTAssertTrue(Conversations.isOpen(first, completedLessons: 11, done: []))
        XCTAssertFalse(Conversations.isOpen(second, completedLessons: 22, done: []))
        XCTAssertTrue(Conversations.isOpen(second, completedLessons: 11, done: [1]))
        XCTAssertFalse(Conversations.isOpen(second, completedLessons: 10, done: [1]))
    }

    func testConversationsArePartOfTheFullPurchase() {
        XCTAssertTrue(Conversations.all.allSatisfy { !Access.isFree(conversationID: $0.id) })
    }

    func testMeaningsAreDistinctSoTheQuizHasOneRightAnswer() {
        let meanings = Conversations.all.flatMap { $0.lines.map { $0.meaning } }
        XCTAssertEqual(Set(meanings).count, meanings.count)
    }

    func testQuizAsksThreeDifferentLinesInBothVoices() {
        for conversation in Conversations.all {
            let asked = conversation.quizLines
            XCTAssertEqual(Set(asked.map { $0.number }).count, 3, conversation.title)
            XCTAssertEqual(Set(asked.map { $0.voice }), [.eka, .giorgi], conversation.title)
            XCTAssertGreaterThanOrEqual(conversation.lines.count, 3)
        }
    }

    func testClipsAreNamedByLine() {
        let lines = Conversations.all.flatMap { $0.lines }
        XCTAssertEqual(lines.first?.clip, "dialogue-01")
        XCTAssertEqual(lines.last?.clip, "dialogue-96")
        XCTAssertEqual(Set(lines.map { $0.clip }).count, 96)
    }

    func testRomanizerSpellsLikeTheCourse() {
        for word in Curriculum.lessons.flatMap({ $0.words }) {
            XCTAssertEqual(Romanizer.latin(word.glyph), word.latin, word.glyph)
        }
        for phrase in Phrasebook.units.flatMap({ $0.phrases }) {
            XCTAssertEqual(Romanizer.latin(phrase.glyph), phrase.latin, phrase.glyph)
        }
        XCTAssertEqual(Romanizer.latin("ნაღდი ფულით გადავიხდით."), "naghdi pulit gadavikhdit.")
    }
}
