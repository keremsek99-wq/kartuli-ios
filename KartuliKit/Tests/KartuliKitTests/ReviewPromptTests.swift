import XCTest
@testable import KartuliKit

final class ReviewPromptTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func date(month: Int = 1, day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    private func adding(days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date)!
    }

    /// A learner who already cleared the lesson and day gates, and has never been asked.
    private func readyLedger(firstLaunch: Date? = nil) -> ReviewPrompt.Ledger {
        ReviewPrompt.Ledger(firstLaunch: firstLaunch ?? date(day: 1))
    }

    private func ask(
        _ moment: ReviewPrompt.Moment,
        lessons: Int = 4,
        ledger: ReviewPrompt.Ledger? = nil,
        version: String = "1.0.7",
        now: Date? = nil
    ) -> Bool {
        ReviewPrompt.shouldAsk(
            moment: moment,
            lessonsCompleted: lessons,
            ledger: ledger ?? readyLedger(),
            version: version,
            now: now ?? adding(days: ReviewPrompt.minimumDaysSinceFirstLaunch, to: date(day: 1)),
            calendar: calendar
        )
    }

    func testThresholdsMatchTheCourse() {
        XCTAssertEqual(ReviewPrompt.minimumLessons, 3)
        XCTAssertEqual(ReviewPrompt.minimumDaysSinceFirstLaunch, 2)
        XCTAssertEqual(ReviewPrompt.cooldownDays, 120)
        XCTAssertEqual(ReviewPrompt.minimumSignStars, 2)
        XCTAssertEqual(Access.freeLessons, 3)
    }

    func testLessonAfterTheFreeTierAsksOnceTheDaysHavePassed() {
        XCTAssertTrue(ask(.lesson(Access.freeLessons + 1), lessons: Access.freeLessons + 1))
    }

    func testFreeLessonsNeverAsk() {
        let later = adding(days: 10, to: date(day: 1))
        XCTAssertFalse(ask(.lesson(1), lessons: 1, now: later))
        XCTAssertFalse(ask(.lesson(2), lessons: 2, now: later))
        XCTAssertFalse(ask(.lesson(Access.freeLessons), lessons: Access.freeLessons, now: later))
    }

    func testSameDayAndTheNextDayDoNotAsk() {
        let first = date(day: 1, hour: 8)
        let ledger = readyLedger(firstLaunch: first)
        XCTAssertFalse(ask(.lesson(4), ledger: ledger, now: date(day: 1, hour: 23)))
        XCTAssertFalse(ask(.lesson(4), ledger: ledger, now: adding(days: 1, to: first)))
        XCTAssertTrue(ask(.lesson(4), ledger: ledger, now: adding(days: 2, to: first)))
    }

    func testALessonThatWasNotActuallyFinishedDoesNotAsk() {
        XCTAssertFalse(ask(.lesson(4), lessons: 3))
    }

    func testFewerThanThreeLessonsDoesNotAsk() {
        let later = adding(days: 5, to: date(day: 1))
        XCTAssertFalse(ask(.phrases, lessons: 2, now: later))
        XCTAssertFalse(ask(.jar, lessons: 2, now: later))
        XCTAssertFalse(ask(.signs(stars: 3), lessons: 2, now: later))
    }

    func testPhraseUnitAndCleanJarAskAfterThreeLessons() {
        XCTAssertTrue(ask(.phrases, lessons: 3))
        XCTAssertTrue(ask(.jar, lessons: 3))
    }

    func testSignRoundNeedsTwoStars() {
        XCTAssertFalse(ask(.signs(stars: 0), lessons: 4))
        XCTAssertFalse(ask(.signs(stars: 1), lessons: 4))
        XCTAssertTrue(ask(.signs(stars: 2), lessons: 4))
        XCTAssertTrue(ask(.signs(stars: 3), lessons: 4))
    }

    func testMissingFirstLaunchOrVersionDoesNotAsk() {
        XCTAssertFalse(ask(.lesson(4), ledger: ReviewPrompt.Ledger()))
        XCTAssertFalse(ask(.lesson(4), version: ""))
        XCTAssertFalse(ask(.lesson(4), version: " "))
    }

    func testOncePerVersionEvenAfterTheCooldown() {
        var ledger = readyLedger()
        ledger.markAsked(version: "1.0.7", at: date(day: 1))
        let muchLater = adding(days: ReviewPrompt.cooldownDays + 40, to: date(day: 1))
        XCTAssertFalse(ask(.lesson(6), ledger: ledger, version: "1.0.7", now: muchLater))
    }

    func testANewVersionStillWaitsOutTheCooldown() {
        var ledger = readyLedger()
        ledger.markAsked(version: "1.0.7", at: date(day: 1))
        let tooSoon = adding(days: ReviewPrompt.cooldownDays - 1, to: date(day: 1))
        let ready = adding(days: ReviewPrompt.cooldownDays, to: date(day: 1))
        XCTAssertFalse(ask(.jar, lessons: 8, ledger: ledger, version: "1.0.8", now: tooSoon))
        XCTAssertTrue(ask(.jar, lessons: 8, ledger: ledger, version: "1.0.8", now: ready))
    }

    func testAnAskWithNoDateDoesNotAskAgain() {
        var ledger = readyLedger()
        ledger.askedVersion = "1.0.6"
        let later = adding(days: 400, to: date(day: 1))
        XCTAssertFalse(ask(.phrases, lessons: 5, ledger: ledger, version: "1.0.7", now: later))
    }

    func testEarliestPlayedDay() {
        let zone = TimeZone(secondsFromGMT: 0)!
        XCTAssertNil(ReviewPrompt.earliestPlayedDay(nil, timeZone: zone))
        XCTAssertNil(ReviewPrompt.earliestPlayedDay([], timeZone: zone))
        XCTAssertNil(ReviewPrompt.earliestPlayedDay(["nope"], timeZone: zone))
        let parsed = ReviewPrompt.earliestPlayedDay(["2026-01-05", "2026-01-01", "2026-03-02"], timeZone: zone)
        XCTAssertEqual(parsed, date(day: 1, hour: 0))
    }

    func testFirstLaunchMovesEarlierButNotLater() {
        var ledger = ReviewPrompt.Ledger()
        let now = date(month: 3, day: 1)
        ledger.ensureFirstLaunch(now: now, earliestPlayedDay: date(day: 1, hour: 0))
        XCTAssertEqual(ledger.firstLaunch, date(day: 1, hour: 0))
        ledger.ensureFirstLaunch(now: now, earliestPlayedDay: date(month: 6, day: 1))
        XCTAssertEqual(ledger.firstLaunch, date(day: 1, hour: 0))
        ledger.ensureFirstLaunch(now: date(day: 15), earliestPlayedDay: nil)
        XCTAssertEqual(ledger.firstLaunch, date(day: 1, hour: 0))
    }

    func testFirstLaunchWithoutHistoryIsNow() {
        var ledger = ReviewPrompt.Ledger()
        let now = date(month: 4, day: 2, hour: 9)
        ledger.ensureFirstLaunch(now: now, earliestPlayedDay: nil)
        XCTAssertEqual(ledger.firstLaunch, now)
        ledger.ensureFirstLaunch(now: now, earliestPlayedDay: adding(days: 3, to: now))
        XCTAssertEqual(ledger.firstLaunch, now)
    }

    func testLegacyAskStampsThisVersionAndDoesNotOverwrite() {
        var ledger = ReviewPrompt.Ledger(firstLaunch: date(day: 1))
        let now = date(month: 2, day: 1)
        ledger.noteLegacyAsk(hadAsked: false, version: "1.0.7", now: now)
        XCTAssertNil(ledger.askedVersion)
        ledger.noteLegacyAsk(hadAsked: true, version: "", now: now)
        XCTAssertNil(ledger.askedVersion)
        ledger.noteLegacyAsk(hadAsked: true, version: "1.0.7", now: now)
        XCTAssertEqual(ledger.askedVersion, "1.0.7")
        XCTAssertEqual(ledger.askedAt, now)
        ledger.noteLegacyAsk(hadAsked: true, version: "1.0.8", now: adding(days: 1, to: now))
        XCTAssertEqual(ledger.askedVersion, "1.0.7")
        XCTAssertFalse(ask(.lesson(8), lessons: 8, ledger: ledger, version: "1.0.7", now: adding(days: 3, to: now)))
    }

    func testLedgerRoundTripsThroughUserDefaults() {
        let suite = "kartuli.review.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var ledger = ReviewPrompt.Ledger()
        ledger.ensureFirstLaunch(now: date(month: 5, day: 2), earliestPlayedDay: date(day: 4, hour: 0))
        ledger.markAsked(version: "1.0.7", at: date(month: 5, day: 20, hour: 15))
        ledger.save(to: defaults)
        XCTAssertEqual(ReviewPrompt.Ledger.load(from: defaults), ledger)
        let empty = UserDefaults(suiteName: suite + ".empty")!
        defer { empty.removePersistentDomain(forName: suite + ".empty") }
        XCTAssertEqual(ReviewPrompt.Ledger.load(from: empty), ReviewPrompt.Ledger())
    }
}
