import XCTest
@testable import KartuliKit

final class StorefrontNoteTests: XCTestCase {
    func testOnlyTheRussiaStorefrontGetsANote() {
        XCTAssertEqual(StorefrontNote.note(for: "RUS"), .russia)
        XCTAssertEqual(StorefrontNote.note(for: "rus"), .russia)
        XCTAssertEqual(StorefrontNote.note(for: " RUS "), .russia)
        for other in ["USA", "DEU", "TUR", "UKR", "GEO", "BLR", "KAZ", "RU", ""] {
            XCTAssertNil(StorefrontNote.note(for: other), other)
        }
        // StoreKit has not answered yet: no note rather than a guess.
        XCTAssertNil(StorefrontNote.note(for: nil))
    }

    func testTheNoteIsRussianAndPointsNowhereOutsideTheAppStore() {
        let note = StorefrontNote.russia
        XCTAssertEqual(note.language, "ru")
        for text in [note.lead, note.body] {
            XCTAssertFalse(text.isEmpty)
            XCTAssertTrue(text.unicodeScalars.contains { (0x0400...0x04FF).contains($0.value) }, text)
            // No link, address or other way to pay: App Review guideline 3.1.1.
            for banned in ["http", "www", ".ru", ".com", "@", "сайт", "карт"] {
                XCTAssertFalse(text.lowercased().contains(banned), "\(banned) in \(text)")
            }
        }
        // It keeps the facts it states: no new payments, an Apple Account balance still pays.
        XCTAssertTrue(note.lead.contains("App Store"))
        XCTAssertTrue(note.body.contains("Apple Account"))
        XCTAssertTrue(note.body.contains("Kartuli Full"))
    }
}
