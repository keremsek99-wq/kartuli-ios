import Foundation

/// The plan shown once, after the first lesson: why the learner is here, how many lessons a day they mean to do,
/// and the dates that follow. Everything is counted from the course itself, so the plan never promises more
/// than the app holds.
public enum LearningPlan {
    /// The same four answers the old "Why Georgian?" screen offered; their English is the content key.
    public enum Reason: String, CaseIterable, Sendable {
        case family = "Family"
        case travel = "Travel"
        case roots = "Roots"
        case script = "The script"
    }

    /// Lessons a day to pick from. One lesson takes three to four minutes.
    public static let paces = [1, 2]
    public static let defaultPace = 1

    /// The lesson after which every letter is known.
    public static var alphabetLesson: Int { Curriculum.lessons.filter { !$0.isWordPack }.map { $0.id }.max() ?? 0 }
    public static var lastLesson: Int { Curriculum.lessons.map { $0.id }.max() ?? 0 }
    public static var letterCount: Int { Curriculum.teachingOrder.count }
    public static var wordCount: Int { Curriculum.lessons.reduce(0) { $0 + $1.words.count } }

    /// Days until `lesson` is finished when `done` lessons are finished today and `pace` more follow each day,
    /// starting tomorrow.
    public static func days(until lesson: Int, after done: Int, pace: Int) -> Int {
        let left = max(0, lesson - done)
        let perDay = max(1, pace)
        return (left + perDay - 1) / perDay
    }

    public static func date(until lesson: Int, after done: Int, pace: Int, from start: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: days(until: lesson, after: done, pace: pace), to: start) ?? start
    }
}

/// A handful of words worth saying on the first day, long before the letters to read them are learned.
/// They are taken from the course, so each one has its recordings and comes back later as reading.
public enum SayItToday {
    public static let glyphs = ["გამარჯობა", "მადლობა", "კი", "არა", "ბოდიში", "გაუმარჯოს", "ღვინო", "ხაჭაპური", "რამდენი", "ნახვამდის"]

    public static var words: [Word] {
        let all = Curriculum.lessons.flatMap { $0.words }
        return glyphs.compactMap { glyph in all.first { $0.glyph == glyph } }
    }

    /// The first lesson after which every letter of the word is known.
    public static func readable(after word: Word) -> Int? {
        let letters = Set(word.glyph.map { String($0) })
        return Curriculum.lessons.map { $0.id }.sorted().first { id in
            letters.isSubset(of: Set(Curriculum.lettersOwned(afterLessons: id)))
        }
    }
}
