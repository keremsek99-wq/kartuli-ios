import Foundation

/// Progress mirrored to the learner's own iCloud key-value store, so a reinstall or a new phone starts where they
/// were. Nothing goes to a server of ours; without an iCloud account every call quietly does nothing.
enum CloudProgress {
    private static let key = "kartuli.saved.v1"

    static func load() -> AppModel.Saved? {
        guard let data = NSUbiquitousKeyValueStore.default.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(AppModel.Saved.self, from: data)
    }

    static func save(_ data: Data) {
        NSUbiquitousKeyValueStore.default.set(data, forKey: key)
    }

    /// How far along a copy is, to decide which one wins: lessons first, then jars and how far each has come,
    /// then sentence units and sign stars.
    static func score(_ saved: AppModel.Saved) -> Int {
        saved.completedLessons * 100_000
            + saved.jars.reduce(0) { $0 + 100 + $1.restDays + ($1.served ? 50 : 0) }
            + (saved.donePhrases?.count ?? 0) * 10
            + (saved.signStars?.values.reduce(0, +) ?? 0)
    }
}
