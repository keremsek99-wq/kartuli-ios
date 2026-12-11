import Foundation

/// "33 letters in January": from 1 to 31 January, Home counts every letter the learner can read.
/// Letters learned before January count too, so nobody starts behind. The first three lessons (ten letters)
/// are free; the other twenty-three letters come with Kartuli Full.
public enum JanuaryChallenge {
    public static let goal = 33

    /// True on every day of January, in the learner's own calendar.
    public static func isOn(_ date: Date, calendar: Calendar = .current) -> Bool {
        calendar.component(.month, from: date) == 1
    }

    /// True in December: Home already shows the card, marked as starting on 1 January (the App Store lists the
    /// event from mid-December, and App Review sees the app before January).
    public static func isComing(_ date: Date, calendar: Calendar = .current) -> Bool {
        calendar.component(.month, from: date) == 12
    }

    /// Letters the learner can read after this many finished lessons.
    public static func letters(afterLessons count: Int) -> Int {
        min(goal, Curriculum.lettersOwned(afterLessons: count).count)
    }

    public static func isDone(afterLessons count: Int) -> Bool {
        letters(afterLessons: count) >= goal
    }

    /// Letters the free lessons teach.
    public static var freeLetters: Int {
        Curriculum.lettersOwned(afterLessons: Access.freeLessons).count
    }
}
