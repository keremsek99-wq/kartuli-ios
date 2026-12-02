import XCTest
@testable import KartuliKit

final class KartuliKitTests: XCTestCase {
    func testTeachingOrderIsTheFullAlphabetOnce() {
        XCTAssertEqual(Curriculum.teachingOrder.count, 33)
        XCTAssertEqual(Set(Curriculum.teachingOrder).count, 33)
    }

    func testLessonsFollowTheTeachingOrder() {
        let taught = Curriculum.lessons.flatMap { $0.letters.map { $0.glyph } }
        XCTAssertEqual(taught, Array(Curriculum.teachingOrder.prefix(taught.count)))
    }

    func testEveryWordIsReadableWhenItAppears() {
        for lesson in Curriculum.lessons {
            let owned = Set(Curriculum.lettersOwned(afterLessons: lesson.id))
            for word in lesson.words {
                for character in word.glyph {
                    XCTAssertTrue(owned.contains(String(character)), "\(word.glyph) in lesson \(lesson.id) uses \(character) too early")
                }
            }
        }
    }

    func testTheLessonsCoverTheWholeAlphabet() {
        XCTAssertEqual(Curriculum.lessons.map { $0.id }, Array(1...11))
        XCTAssertEqual(Curriculum.lettersOwned(afterLessons: 11), Curriculum.teachingOrder)
        XCTAssertEqual(Curriculum.lettersOwned(afterLessons: 4).count, 12)
    }

    func testSeats() {
        XCTAssertEqual(Seat.current(served: 0).english, "guest")
        XCTAssertEqual(Seat.current(served: 20).english, "cupbearer")
        XCTAssertEqual(Seat.current(served: 60).english, "toastmaster")
        XCTAssertEqual(Seat.next(served: 4)?.remaining, 16)
        XCTAssertNil(Seat.next(served: 45))
    }

    func testFindRowsHoldTheTargetAndDecoys() {
        for lesson in Curriculum.lessons {
            for round in lesson.rounds {
                guard let target = round.findTarget else { continue }
                let hits = round.findRow.filter { $0 == target }.count
                XCTAssertGreaterThanOrEqual(hits, 3)
                XCTAssertGreaterThan(round.findRow.count, hits)
                XCTAssertEqual(round.findRow.count, 12)
            }
        }
    }

    func testNames() {
        XCTAssertEqual(NameTransliterator.glyphs(for: "Daniel").joined(), "დანიელ")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Anna").joined(), "ანა")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Emma").joined(), "ემა")
        XCTAssertEqual(NameTransliterator.glyphs(for: "Sasha").joined(), "საშა")
        XCTAssertEqual(NameTransliterator.glyphs(for: "  ").joined(), "")
    }

    func testJarRestsThenClimbsThenIsServed() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let day: TimeInterval = 86_400
        var jar = Jar(id: "l1", label: "ამდე", words: [Word("მამა", "mama", "father")], sealedAt: start)
        XCTAssertEqual(Cellar.status(of: jar, now: start), .resting(unitsLeft: 1))
        XCTAssertEqual(Cellar.status(of: jar, now: start.addingTimeInterval(day)), .ready)

        jar = Cellar.opened(jar, success: true, now: start.addingTimeInterval(day))
        XCTAssertEqual(jar.restDays, 2)
        jar = Cellar.opened(jar, success: true, now: start.addingTimeInterval(3 * day))
        XCTAssertEqual(jar.restDays, 4)
        XCTAssertFalse(jar.served)
        jar = Cellar.opened(jar, success: true, now: start.addingTimeInterval(7 * day))
        XCTAssertTrue(jar.served)
        XCTAssertEqual(Cellar.status(of: jar, now: start), .served)
        XCTAssertEqual(Cellar.servedWords([jar]), 1)
    }

    func testAMissResealsForOneDay() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        var jar = Jar(id: "l1", label: "ამდე", words: [], sealedAt: start, restDays: 4)
        jar = Cellar.opened(jar, success: false, now: start)
        XCTAssertEqual(jar.restDays, 1)
        XCTAssertFalse(jar.served)
    }

    func testShortUnitMakesJarsReadyInMinutes() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let jar = Jar(id: "l1", label: "ამდე", words: [], sealedAt: start)
        XCTAssertEqual(Cellar.status(of: jar, now: start.addingTimeInterval(61), unit: 60), .ready)
        XCTAssertEqual(Cellar.readyCount([jar], now: start.addingTimeInterval(61), unit: 60), 1)
    }

    func testTraceJudgement() {
        var target: [TracePoint] = []
        for step in 0...20 { target.append(TracePoint(x: Double(step) * 5, y: 0)) }
        let good = target.map { TracePoint(x: $0.x, y: 2) }
        let short = Array(good.prefix(5))
        let wild = (0...20).map { TracePoint(x: Double($0) * 5, y: 80) }
        XCTAssertTrue(TraceMath.passes(target: target, stroke: good, radius: 8))
        XCTAssertFalse(TraceMath.passes(target: target, stroke: short, radius: 8))
        XCTAssertFalse(TraceMath.passes(target: target, stroke: wild, radius: 8))
        XCTAssertFalse(TraceMath.passes(target: target, stroke: [], radius: 8))
    }
}
