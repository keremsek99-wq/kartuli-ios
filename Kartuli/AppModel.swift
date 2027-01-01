import Combine
import Foundation
import SwiftUI
import KartuliKit

@MainActor
final class AppModel: ObservableObject {
    enum Route: Equatable {
        case welcome
        case why
        case name
        case lesson(Int)
        case phrases(Int)
        case signs(Int)
        case conversation(Int)
        case home
    }

    struct Saved: Codable {
        var name: String = ""
        var reason: String = ""
        var completedLessons: Int = 0
        var jars: [Jar] = []
        var fastRest: Bool = false
        /// Optional so that progress saved by earlier builds still loads.
        var donePhrases: [Int]?
        /// Calendar days (yyyy-MM-dd) on which the app was opened. A count, never a streak.
        var playedDays: [String]?
        /// Best stars per sign round, keyed by the round's id.
        var signStars: [String: Int]?
        /// The learner's own correction of their name's spelling. Used only while it still fits the name.
        var nameSpelling: [String]?
        /// Tester switch: behave as if the purchase were owned.
        var testerPremium: Bool?
        /// Lessons after which the system rating prompt has already been asked for.
        var reviewAsks: [Int]?
        /// Where the learner left lessons, so each starts there next time instead of from the beginning.
        /// The most recent few are kept.
        var lessonPlaces: [LessonPlace]?
        /// Lessons a day the learner chose in the plan after lesson 1; nil until the plan has been shown.
        var pace: Int?
        /// Conversations listened to the end, by id.
        var doneConversations: [Int]?
        /// The name screen was passed and lesson 1 began.
        var onboarded: Bool?
    }

    func place(inLesson id: Int) -> LessonPlace? {
        saved.lessonPlaces?.first { $0.lessonID == id }
    }

    func keep(_ place: LessonPlace) {
        var places = (saved.lessonPlaces ?? []).filter { $0.lessonID != place.lessonID }
        places.insert(place, at: 0)
        let kept = Array(places.prefix(5))
        if kept != saved.lessonPlaces { saved.lessonPlaces = kept }
    }

    func forgetPlace(inLesson id: Int) {
        guard let places = saved.lessonPlaces, places.contains(where: { $0.lessonID == id }) else { return }
        saved.lessonPlaces = places.filter { $0.lessonID != id }
    }

    struct LessonPlace: Codable, Equatable {
        var lessonID: Int
        var position: Int
        /// The lesson's step count when it was left; if a later build changes the lesson, the place is ignored.
        var steps: Int
        /// Words read wrong so far, which come round once more before the end.
        var missed: [String]
    }

    private static let key = "kartuli.saved.v1"

    @Published var saved: Saved {
        didSet {
            persist()
            JarNotifications.reschedule(jars: saved.jars, unit: restUnit)
        }
    }
    /// nil until the system has been asked what the learner chose.
    @Published var remindersAllowed: Bool?
    @Published var route: Route
    /// Set when a lesson worth asking about has just been finished; Home asks once it is on screen.
    @Published var reviewDue = false

    /// First finishes after which a rating is asked for. The system shows the prompt at most three times a year.
    static let reviewLessons: Set<Int> = [2, 6, 12]

    /// Progress was already here when the app started: an update from an older version, or a reinstall that found
    /// the iCloud copy. Such an install is not counted as a first launch.
    let startedWithProgress: Bool

    let store = Store()
    private var storeWatch: AnyCancellable?
    private var cloudWatch: NSObjectProtocol?
    /// Set by reset(): the next save may replace the iCloud copy with an empty one.
    private var allowEmptyCloud = false
    /// Debug demo mode only: sample progress must never reach, or be replaced by, the learner's iCloud copy.
    private var cloudOff = false

    /// True once the one-time purchase is owned (or, outside the App Store, a tester has switched it on).
    var isPremium: Bool { store.owned || (Build.isTester && saved.testerPremium == true) }

    /// The tester's one-minute day. Ignored in an App Store install even if an older build saved it as on.
    var fastRest: Bool { Build.isTester && saved.fastRest }

    func canOpen(lessonID: Int) -> Bool {
        isPremium || Access.isFree(lessonID: lessonID) || lessonID <= saved.completedLessons
    }

    init() {
        var loaded = Saved()
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let decoded = try? JSONDecoder().decode(Saved.self, from: data) {
            loaded = decoded
        }
        // A reinstall or a new phone: the learner's iCloud copy is further along than this device, so start from it.
        if let cloud = CloudProgress.load(), CloudProgress.score(cloud) > CloudProgress.score(loaded) {
            loaded = cloud
        }
        startedWithProgress = loaded.completedLessons > 0 || loaded.onboarded == true
            || !(loaded.lessonPlaces ?? []).isEmpty || !loaded.name.isEmpty
        let before = try? JSONEncoder().encode(loaded)
        Self.sealMissingPhraseJars(in: &loaded)
        Self.markToday(in: &loaded)
        // A learner who began lesson 1 and left goes straight back into it, at the step they reached,
        // instead of through the welcome and name screens again.
        let begun = loaded.onboarded == true || (loaded.lessonPlaces ?? []).contains(where: { $0.lessonID == 1 })
        var startRoute: Route = loaded.completedLessons > 0 ? .home : (begun ? .lesson(1) : .welcome)
        #if DEBUG
        if let demo = Self.demoState() {
            loaded = demo.saved
            startRoute = demo.route
            demoSheet = demo.sheet
            cloudOff = true
        }
        #endif
        saved = loaded
        route = startRoute
        // Screens watch the model, so pass the store's changes on.
        storeWatch = store.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }
        // didSet does not run inside init, so keep the seal time of a jar added just now.
        if (try? JSONEncoder().encode(loaded)) != before { persist() }
        // iCloud can arrive a few seconds after a fresh install, or from the learner's other device.
        cloudWatch = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: NSUbiquitousKeyValueStore.default,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.adoptCloudIfAhead() }
        }
        NSUbiquitousKeyValueStore.default.synchronize()
    }

    /// Take the iCloud copy when it holds more progress than this device, and leave the first screens if it does.
    private func adoptCloudIfAhead() {
        guard !cloudOff, let cloud = CloudProgress.load(), CloudProgress.score(cloud) > CloudProgress.score(saved) else { return }
        saved = cloud
        if cloud.completedLessons > 0, [.welcome, .why, .name].contains(route) { route = .home }
    }

    #if DEBUG
    /// A sheet Home opens on launch, for screenshots (see demoState).
    var demoSheet: String?

    /// The `-demoScreen` launch argument, for views that show a passing state on purpose (lessonwin, locked).
    static var demoScreen: String? { UserDefaults.standard.string(forKey: "demoScreen") }

    /// Debug builds only: launch arguments that put the app on a given screen with sample progress, so CI can
    /// take screenshots of every screen in every language. `-demoScreen home|welcome|name|lesson|phrases|signs|
    /// paywall|cellar|profile|table|letters|widget|lessonwin|firstwin|continue|locked|januarysoon|january|januarydone|plan|sayit|
    /// conversation|conversationquiz|conversationwin|conversations|namecard|namecardedit|namecardexport|namerow`, `-demoName Nino`, `-demoLessons 5`. Nothing here exists in a Release build.
    private static func demoState() -> (saved: Saved, route: Route, sheet: String?)? {
        let defaults = UserDefaults.standard
        guard let screen = defaults.string(forKey: "demoScreen") else { return nil }
        var demo = Saved()
        demo.name = defaults.string(forKey: "demoName") ?? "Nino"
        let lessons = max(0, min(defaults.integer(forKey: "demoLessons"), Curriculum.lessons.count))
        demo.completedLessons = lessons
        let now = Date()
        for lesson in Curriculum.lessons.sorted(by: { $0.id < $1.id }) where lesson.id <= lessons {
            // A mix of served, ready and resting jars, so the cellar and the table both have something to show.
            let served = lesson.id <= 2
            let ready = lesson.id % 2 == 1 && !served
            demo.jars.append(Jar(
                id: "lesson-\(lesson.id)",
                label: lesson.isWordPack ? (lesson.rounds.first?.word.glyph ?? "") : lesson.letters.map { $0.glyph }.joined(),
                words: lesson.words,
                sealedAt: now.addingTimeInterval(ready ? -3 * 86_400 : -3_600),
                restDays: ready ? 2 : 4,
                served: served
            ))
        }
        demo.playedDays = (0..<max(lessons, 1)).map { "2026-11-\(String(format: "%02d", $0 + 1))" }
        demo.reviewAsks = Array(reviewLessons)
        let route: Route
        var sheet: String?
        switch screen {
        case "welcome": route = .welcome
        case "name": route = .name
        case "lesson": route = .lesson(min(lessons + 1, Curriculum.lessons.count))
        // The end of the next lesson (with -demoLessons 2: lesson 3, the last free one, and its note).
        case "lessonwin": route = .lesson(min(lessons + 1, Curriculum.lessons.count))
        // The end of lesson 1 on the first pass (with -demoLessons 0): the first walnut is dipped.
        case "firstwin": route = .lesson(1)
        // Home with the next lesson left halfway, so its button says Continue.
        case "continue":
            route = .home
            demo.lessonPlaces = [LessonPlace(lessonID: min(lessons + 1, Curriculum.lessons.count), position: 2, steps: 0, missed: [])]
        // The plan after lesson 1 (with -demoLessons 1, so its dates count from a finished first lesson).
        case "plan": route = .lesson(1)
        case "phrases": route = .phrases(1)
        case "signs": route = .signs(1)
        // A conversation and its steps (ConversationView reads the screen name), and Home scrolled to the
        // conversations with the first one finished (with -demoLessons 12 or more).
        case "conversation", "conversationquiz", "conversationwin": route = .conversation(1)
        case "conversations":
            route = .home
            demo.testerPremium = true
            demo.doneConversations = [1]
        case "paywall", "cellar", "profile", "table", "letters", "sayit", "namecard", "namecardedit", "namecardexport": route = .home; sheet = screen
        default: route = .home
        }
        return (demo, route, sheet)
    }
    #endif

    private func persist() {
        if let data = try? JSONEncoder().encode(saved) {
            // Never let an empty or behind device overwrite the learner's progress in iCloud; erasing on purpose may.
            if !cloudOff, allowEmptyCloud || CloudProgress.score(saved) >= (CloudProgress.load().map(CloudProgress.score) ?? 0) {
                CloudProgress.save(data)
            }
            allowEmptyCloud = false
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }

    /// Length of one rest "day". Testers can shorten it to a minute.
    var restUnit: TimeInterval { fastRest ? 60 : 86_400 }

    var ownedLetters: [String] { Curriculum.lettersOwned(afterLessons: saved.completedLessons) }

    /// kartuli://january, the App Store event's link: Home, where the January card is. A lesson left this way keeps
    /// its step (it is kept whenever the app leaves the screen); someone still in the first screens stays there.
    func open(_ url: URL) {
        guard url.scheme == "kartuli" else { return }
        switch route {
        case .welcome, .why, .name: return
        default: route = .home
        }
    }

    var nextLesson: Lesson? { Curriculum.lesson(saved.completedLessons + 1) }

    var nameGlyphs: [String] {
        let base = NameTransliterator.glyphs(for: saved.name, language: Locale.current.language.languageCode?.identifier)
        if let fixed = saved.nameSpelling, fixed.count == base.count { return fixed }
        return base
    }

    /// Switch one letter of the name to the next in its family (კ → ქ → ყ).
    func switchNameLetter(at index: Int) {
        var glyphs = nameGlyphs
        guard glyphs.indices.contains(index) else { return }
        glyphs[index] = NameTransliterator.alternative(to: glyphs[index])
        saved.nameSpelling = glyphs
    }

    func readyJars(now: Date) -> [Jar] {
        saved.jars.filter { Cellar.status(of: $0, now: now, unit: restUnit) == .ready }
    }

    func finish(_ lesson: Lesson) {
        guard lesson.id == saved.completedLessons + 1 else { return }
        var next = saved
        if Self.reviewLessons.contains(lesson.id), !(next.reviewAsks ?? []).contains(lesson.id) {
            next.reviewAsks = (next.reviewAsks ?? []) + [lesson.id]
            reviewDue = true
        }
        next.completedLessons = lesson.id
        Self.markToday(in: &next)
        next.jars.append(
            Jar(
                id: "lesson-\(lesson.id)",
                label: lesson.isWordPack ? (lesson.rounds.first?.word.glyph ?? "") : lesson.letters.map { $0.glyph }.joined(),
                words: lesson.words,
                sealedAt: Date()
            )
        )
        saved = next
    }

    /// Tester shortcut: finish every remaining lesson at once, sealing a jar for each as play would.
    func finishAllLessons() {
        saved.testerPremium = true
        for lesson in Curriculum.lessons.sorted(by: { $0.id < $1.id }) where lesson.id > saved.completedLessons {
            finish(lesson)
        }
    }

    func finishPhrases(_ id: Int) {
        var next = saved
        var done = next.donePhrases ?? []
        if !done.contains(id) { done.append(id) }
        next.donePhrases = done
        Self.markToday(in: &next)
        Self.sealMissingPhraseJars(in: &next)
        saved = next
    }

    private static func markToday(in saved: inout Saved) {
        guard saved.completedLessons > 0 else { return }
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: Date())
        var days = saved.playedDays ?? []
        if !days.contains(today) { days.append(today) }
        saved.playedDays = days
    }

    /// Every finished sentence unit rests in the cellar. Units finished before this existed are sealed now.
    private static func sealMissingPhraseJars(in saved: inout Saved) {
        for id in saved.donePhrases ?? [] {
            guard let unit = Phrasebook.unit(id) else { continue }
            if !saved.jars.contains(where: { $0.id == Phrasebook.jarID(for: unit) }) {
                saved.jars.append(Phrasebook.jar(for: unit, sealedAt: Date()))
            }
        }
    }

    func finishConversation(_ id: Int) {
        var next = saved
        var done = next.doneConversations ?? []
        if !done.contains(id) { done.append(id) }
        next.doneConversations = done
        Self.markToday(in: &next)
        saved = next
    }

    func signStars(_ id: Int) -> Int { saved.signStars?[String(id)] ?? 0 }

    func recordSigns(_ id: Int, stars: Int) {
        var next = saved
        var best = next.signStars ?? [:]
        best[String(id)] = max(best[String(id)] ?? 0, stars)
        next.signStars = best
        Self.markToday(in: &next)
        saved = next
    }

    func record(opening jar: Jar, success: Bool) {
        guard let index = saved.jars.firstIndex(where: { $0.id == jar.id }) else { return }
        var next = saved
        next.jars[index] = Cellar.opened(jar, success: success, now: Date())
        saved = next
    }

    func refreshReminderState() async {
        switch await JarNotifications.status() {
        case .notDetermined: remindersAllowed = nil
        case .denied: remindersAllowed = false
        default: remindersAllowed = true
        }
    }

    func turnOnReminders() async {
        remindersAllowed = await JarNotifications.request()
        JarNotifications.reschedule(jars: saved.jars, unit: restUnit)
    }

    func reset() {
        // Erasing on purpose also erases the iCloud copy; otherwise it would come back on the next launch.
        allowEmptyCloud = true
        saved = Saved()
        route = .welcome
    }
}
