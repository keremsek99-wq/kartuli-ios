import Foundation

/// A batch of words sealed to rest. Rest is the spaced-repetition interval.
public struct Jar: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public var label: String
    public var words: [Word]
    public var sealedAt: Date
    public var restDays: Int
    public var served: Bool

    public init(id: String, label: String, words: [Word], sealedAt: Date, restDays: Int = 1, served: Bool = false) {
        self.id = id
        self.label = label
        self.words = words
        self.sealedAt = sealedAt
        self.restDays = restDays
        self.served = served
    }
}

public enum JarStatus: Equatable, Sendable {
    case resting(unitsLeft: Int)
    case ready
    case served
}

public enum Cellar {
    /// Rest intervals in days. A jar opened correctly at the last interval goes to the table.
    public static let ladder: [Int] = [1, 2, 4]

    /// `unit` is the length of one "day" in seconds, so testers can shorten it.
    public static func status(of jar: Jar, now: Date, unit: TimeInterval = 86_400) -> JarStatus {
        if jar.served { return .served }
        let due = jar.sealedAt.addingTimeInterval(Double(jar.restDays) * unit)
        if now >= due { return .ready }
        let left = Int((due.timeIntervalSince(now) / unit).rounded(.up))
        return .resting(unitsLeft: max(1, left))
    }

    /// Opening with no help: success climbs the ladder or serves the jar, a miss reseals it for one day.
    public static func opened(_ jar: Jar, success: Bool, now: Date) -> Jar {
        var next = jar
        next.sealedAt = now
        guard success else {
            next.restDays = ladder[0]
            return next
        }
        if let index = ladder.firstIndex(of: jar.restDays), index + 1 < ladder.count {
            next.restDays = ladder[index + 1]
        } else {
            next.served = true
        }
        return next
    }

    public static func readyCount(_ jars: [Jar], now: Date, unit: TimeInterval = 86_400) -> Int {
        jars.filter { status(of: $0, now: now, unit: unit) == .ready }.count
    }

    public static func servedWords(_ jars: [Jar]) -> Int {
        jars.filter { $0.served }.reduce(0) { $0 + $1.words.count }
    }
}

/// Where the learner sits at the supra, by how many words they have brought to the table.
public struct Seat: Equatable, Sendable {
    public let georgian: String
    public let english: String
    public let threshold: Int

    public static let ladder: [Seat] = [
        Seat(georgian: "სტუმარი", english: "guest", threshold: 0),
        Seat(georgian: "მერიქიფე", english: "cupbearer", threshold: 20),
        Seat(georgian: "თამადა", english: "toastmaster", threshold: 45)
    ]

    public static func current(served: Int) -> Seat {
        ladder.last { served >= $0.threshold } ?? ladder[0]
    }

    /// The next seat and how many more words it takes, or nil at the head of the table.
    public static func next(served: Int) -> (seat: Seat, remaining: Int)? {
        guard let seat = ladder.first(where: { served < $0.threshold }) else { return nil }
        return (seat, seat.threshold - served)
    }
}
