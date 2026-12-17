import Foundation

/// When Kartuli may ask the system to show its rating prompt.
///
/// The prompt itself is Apple's (`requestReview`). This type only decides whether asking is
/// appropriate. It never picks a star count, and a "no" here is final for that moment: Home simply
/// does not ask. The system may still decline to show anything.
///
/// Thresholds, chosen from how the course is actually shaped:
/// - Three finished lessons. That is the free course (ten letters, twelve words), so the learner
///   has done more than open the app and tap through the first word.
/// - Two calendar days after first launch. Lesson 2 can be finished in the first sitting; a review
///   request does not belong there, or on the day after.
/// - Not on lesson 3. That win is also the "last free lesson" note, and the next tap is the paywall.
///   The first lesson that qualifies is the one after the free tier.
/// - A sentence unit, a clean jar, or a sign round with two or three stars can qualify too, once
///   the lesson and day gates are met. Two stars means about eight in ten signs were read right.
/// - Once per marketing version, and not again until 120 days after the last ask. Apple shows the
///   dialog at most three times in a 365-day period; 120 days stays inside that even when every
///   request is shown. A version bump alone never asks: a win still has to happen.
public enum ReviewPrompt {
    public static let minimumLessons = 3
    public static let minimumDaysSinceFirstLaunch = 2
    public static let cooldownDays = 120
    /// Two stars is 80% of the signs read right (`SignRound.stars`). One star is a mixed round.
    public static let minimumSignStars = 2

    public enum Moment: Equatable, Sendable {
        /// A lesson just finished for the first time. Its id is the lesson number.
        case lesson(Int)
        /// A sentence unit just finished for the first time.
        case phrases
        /// A street-sign round just ended with this many stars (0...3).
        case signs(stars: Int)
        /// A qvevri was opened and every word was recalled.
        case jar
    }

    /// What this install remembers about asking. Kept in UserDefaults, not in the iCloud progress
    /// blob: erasing lessons must not reset it, and another phone has its own system quota.
    public struct Ledger: Equatable, Sendable {
        public var firstLaunch: Date?
        public var askedVersion: String?
        public var askedAt: Date?

        public static let firstLaunchKey = "kartuli.review.firstLaunch"
        public static let askedVersionKey = "kartuli.review.askedVersion"
        public static let askedAtKey = "kartuli.review.askedAt"

        public init(firstLaunch: Date? = nil, askedVersion: String? = nil, askedAt: Date? = nil) {
            self.firstLaunch = firstLaunch
            self.askedVersion = askedVersion
            self.askedAt = askedAt
        }

        public static func load(from defaults: UserDefaults) -> Ledger {
            var ledger = Ledger()
            if defaults.object(forKey: firstLaunchKey) != nil {
                ledger.firstLaunch = Date(timeIntervalSince1970: defaults.double(forKey: firstLaunchKey))
            }
            ledger.askedVersion = defaults.string(forKey: askedVersionKey)
            if defaults.object(forKey: askedAtKey) != nil {
                ledger.askedAt = Date(timeIntervalSince1970: defaults.double(forKey: askedAtKey))
            }
            return ledger
        }

        public func save(to defaults: UserDefaults) {
            if let firstLaunch {
                defaults.set(firstLaunch.timeIntervalSince1970, forKey: Self.firstLaunchKey)
            }
            if let askedVersion {
                defaults.set(askedVersion, forKey: Self.askedVersionKey)
            }
            if let askedAt {
                defaults.set(askedAt.timeIntervalSince1970, forKey: Self.askedAtKey)
            }
        }

        /// Remember the first time this install ran. An earlier played day counts, so someone
        /// updating the app is not treated as a brand-new launch. A later call can only move the
        /// date earlier, which is what happens when iCloud progress arrives a few seconds after launch.
        public mutating func ensureFirstLaunch(now: Date, earliestPlayedDay: Date?) {
            let candidate = earliestPlayedDay.map { min($0, now) } ?? now
            if let existing = firstLaunch {
                if candidate < existing { firstLaunch = candidate }
            } else {
                firstLaunch = candidate
            }
        }

        /// An older build recorded the lessons it had already requested a review after. Treat that
        /// as an ask for this version so the same install is not asked again on the next win.
        public mutating func noteLegacyAsk(hadAsked: Bool, version: String, now: Date) {
            guard hadAsked, askedVersion == nil, !version.isEmpty else { return }
            markAsked(version: version, at: now)
        }

        public mutating func markAsked(version: String, at date: Date) {
            let version = version.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !version.isEmpty else { return }
            askedVersion = version
            askedAt = date
        }
    }

    /// The earliest `yyyy-MM-dd` in `playedDays`, at midnight in `timeZone`. Nil when there is no usable day.
    public static func earliestPlayedDay(_ days: [String]?, timeZone: TimeZone = .current) -> Date? {
        guard let earliest = days?.min(), !earliest.isEmpty else { return nil }
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: earliest)
    }

    public static func shouldAsk(
        moment: Moment,
        lessonsCompleted: Int,
        ledger: Ledger,
        version: String,
        now: Date,
        calendar: Calendar = .current
    ) -> Bool {
        let version = version.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !version.isEmpty, lessonsCompleted >= minimumLessons else { return false }
        switch moment {
        case .lesson(let id):
            // The free lessons, including the last one, are the wrong moment: too early, or the paywall note.
            guard id > Access.freeLessons, lessonsCompleted >= id else { return false }
        case .signs(let stars):
            guard stars >= minimumSignStars else { return false }
        case .phrases, .jar:
            break
        }
        guard let firstLaunch = ledger.firstLaunch else { return false }
        guard days(from: firstLaunch, to: now, calendar: calendar) >= minimumDaysSinceFirstLaunch else { return false }
        // Once for this exact version, whatever the cooldown says.
        if ledger.askedVersion == version { return false }
        if let askedAt = ledger.askedAt {
            guard days(from: askedAt, to: now, calendar: calendar) >= cooldownDays else { return false }
        } else if ledger.askedVersion != nil {
            // Asked, but the date was lost: don't guess that the cooldown has passed.
            return false
        }
        return true
    }

    private static func days(from start: Date, to end: Date, calendar: Calendar) -> Int {
        let from = calendar.startOfDay(for: start)
        let to = calendar.startOfDay(for: end)
        return calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }
}
