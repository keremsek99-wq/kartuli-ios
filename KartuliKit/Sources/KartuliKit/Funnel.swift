import Foundation

/// Anonymous funnel counts. A record is an event name plus coarse dimensions
/// (app version, region code, UI language, distribution, UTC day, and sometimes
/// a lesson number or a paywall source). It never carries an identifier.
public struct FunnelEvent: Equatable, Sendable {
    public var name: String
    public var lesson: Int?
    public var source: String?

    public init(name: String, lesson: Int? = nil, source: String? = nil) {
        self.name = name
        self.lesson = lesson
        self.source = source
    }

    /// The only names the queue will store. The worker allow-list is the same set.
    public static let allowedNames: Set<String> = [
        "first_launch", "app_open", "onboarding_done", "lesson_completed", "free_limit_reached",
        "paywall_shown", "buy_tapped", "purchase_success", "purchase_failed", "purchase_cancelled",
        "name_card_created", "name_card_shared",
        "restore_tapped", "restore_success", "lesson_step", "onboarding_step", "reason_picked",
        "purchase_pending", "purchase_error", "storefront_note", "returned"
    ]

    public static let firstLaunch = FunnelEvent(name: "first_launch")
    public static let appOpen = FunnelEvent(name: "app_open")
    /// The app was opened again after the day of its first launch. The queue works out which `FunnelReturn` it is.
    public static let returned = FunnelEvent(name: "returned")
    public static let onboardingDone = FunnelEvent(name: "onboarding_done")
    public static let freeLimitReached = FunnelEvent(name: "free_limit_reached")
    public static let buyTapped = FunnelEvent(name: "buy_tapped")
    public static let purchaseSuccess = FunnelEvent(name: "purchase_success")
    public static let purchaseFailed = FunnelEvent(name: "purchase_failed")
    /// The App Store put the purchase on hold (Ask to Buy, a bank check). Not a failure: it may still go through.
    public static let purchasePending = FunnelEvent(name: "purchase_pending")
    public static let purchaseCancelled = FunnelEvent(name: "purchase_cancelled")
    /// "Your name in Georgian": a card was made, and the share sheet reported that one was sent or saved. Every time;
    /// never the name.
    public static let nameCardCreated = FunnelEvent(name: "name_card_created")
    public static let nameCardShared = FunnelEvent(name: "name_card_shared")
    public static let restoreTapped = FunnelEvent(name: "restore_tapped")
    public static let restoreSuccess = FunnelEvent(name: "restore_success")

    public static func lessonCompleted(_ lesson: Int) -> FunnelEvent {
        FunnelEvent(name: "lesson_completed", lesson: lesson)
    }

    public static func paywallShown(_ source: String) -> FunnelEvent {
        FunnelEvent(name: "paywall_shown", source: source)
    }

    /// A step of a free lesson reached on the first pass, by kind ("meet1", "find2", "trace", "win"),
    /// so the funnel shows where inside a lesson learners stop.
    public static func lessonStep(_ lesson: Int, _ step: String) -> FunnelEvent {
        FunnelEvent(name: "lesson_step", lesson: lesson, source: step)
    }

    /// An onboarding screen seen on the first run ("welcome", "name"), so the funnel shows where people stop before lesson 1.
    public static func onboardingStep(_ screen: String) -> FunnelEvent {
        FunnelEvent(name: "onboarding_step", source: screen)
    }

    /// The kind of failure behind a `purchase_failed`, sent next to it: one of `FunnelPurchaseError.allowed`.
    public static func purchaseError(_ kind: String) -> FunnelEvent {
        FunnelEvent(name: "purchase_error", source: kind)
    }

    /// The paywall showed the note for a storefront that cannot take new payments ("rus"): once per install.
    public static func storefrontNote(_ key: String) -> FunnelEvent {
        FunnelEvent(name: "storefront_note", source: key)
    }

    /// What brings the learner to Georgian, as chosen on the plan after lesson 1, or "unchosen" when the default was kept.
    public static func reasonPicked(_ reason: String) -> FunnelEvent {
        FunnelEvent(name: "reason_picked", source: reason)
    }
}

/// The kinds of purchase failure `purchase_error` may name. `purchase_failed` stays the total, so a server that
/// does not know `purchase_error` yet still counts every failure.
public enum FunnelPurchaseError {
    /// StoreKit returned a transaction it could not verify.
    public static let verification = "verification"
    /// No connection, or the App Store did not answer.
    public static let network = "network"
    /// Purchases are switched off on this device (Screen Time, a managed device).
    public static let notAllowed = "not_allowed"
    /// The product is not sold in this storefront right now.
    public static let unavailable = "unavailable"
    /// The App Store or the system reported an error of its own.
    public static let system = "system"
    /// Anything else, including results this version of StoreKit does not know.
    public static let other = "other"
    public static let allowed: Set<String> = [verification, network, notAllowed, unavailable, system, other]
}

/// How long after the first launch a `returned` came, in UTC days. Each is counted once per install.
public enum FunnelReturn {
    public static let nextDay = "d1"
    public static let firstWeek = "d2_7"
    public static let allowed: Set<String> = [nextDay, firstWeek]

    public static func key(daysAfterFirstLaunch days: Int) -> String? {
        switch days {
        case 1: return nextDay
        case 2...7: return firstWeek
        default: return nil
        }
    }
}

/// The onboarding screens `onboarding_step` may name.
public enum FunnelOnboarding {
    public static let welcome = "welcome"
    public static let name = "name"
    public static let allowed: Set<String> = [welcome, name]
}

/// The reasons `reason_picked` may name: one per `LearningPlan.Reason`, plus "unchosen" for a default left as it was.
public enum FunnelReason {
    public static let unchosen = "unchosen"
    public static func key(_ reason: LearningPlan.Reason) -> String {
        switch reason {
        case .family: return "family"
        case .travel: return "travel"
        case .roots: return "roots"
        case .script: return "script"
        }
    }
    public static let allowed: Set<String> = Set(LearningPlan.Reason.allCases.map(key)).union([unchosen])
}

/// The steps of a free lesson that `lesson_step` may name: a kind with its round (1 to 9), or a step a lesson has once.
public enum FunnelStep {
    public static let lessons = 1...Access.freeLessons
    public static let single: Set<String> = ["warmup", "retry", "ear", "trace", "win"]
    public static let numbered: Set<String> = ["meet", "read", "find", "spell", "match", "extra"]

    public static func isValid(_ key: String) -> Bool {
        if single.contains(key) { return true }
        guard let last = key.last, let round = last.wholeNumberValue, (1...9).contains(round) else { return false }
        return numbered.contains(String(key.dropLast()))
    }
}

/// Where a paywall was opened from. Anything else is dropped, not stored.
public enum FunnelSource {
    public static let lesson = "lesson"
    public static let phrase = "phrase"
    public static let sign = "sign"
    public static let profile = "profile"
    /// The plan after the first lesson.
    public static let plan = "plan"
    /// The "Say it today" words.
    public static let say = "say"
    /// The note at the end of the last free lesson.
    public static let limit = "limit"
    public static let allowed: Set<String> = [lesson, phrase, sign, profile, plan, say, limit]
}

public enum FunnelDimensions {
    /// ISO region code, or `ZZ` when the setting is missing or more specific than a country.
    public static func region(_ identifier: String?) -> String {
        let raw = (identifier ?? "").trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard raw.count == 2, raw.allSatisfy(\.isLetter) else { return "ZZ" }
        return raw
    }

    /// The language the UI is shown in: the first subtag, two or three letters, or `und`.
    public static func language(_ code: String?) -> String {
        let primary = code?
            .split(whereSeparator: { $0 == "-" || $0 == "_" })
            .first
            .map { String($0).lowercased() } ?? ""
        guard (2...3).contains(primary.count), primary.allSatisfy(\.isLetter) else { return "und" }
        return primary
    }

    /// Marketing version, with spaces and build punctuation removed, capped at 20 characters.
    public static func version(_ raw: String) -> String {
        let cleaned = raw.filter { $0.isLetter || $0.isNumber || $0 == "." || $0 == "_" || $0 == "-" }
        let clipped = String(cleaned.prefix(20))
        return clipped.isEmpty ? "0" : clipped
    }

    /// `appstore`, `testflight`, or `debug`. Anything else is refused so a typo cannot land in the counts.
    public static func env(_ raw: String) -> String? {
        switch raw {
        case "appstore", "testflight", "debug": return raw
        default: return nil
        }
    }

    public static func utcDay(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 1970, parts.month ?? 1, parts.day ?? 1)
    }

    /// Whole days from one `yyyy-MM-dd` to another, or nil when either is not a real day.
    public static func days(from first: String, to second: String) -> Int? {
        guard isDay(first), isDay(second) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        func date(_ value: String) -> Date? {
            let parts = value.split(separator: "-").compactMap { Int($0) }
            return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        }
        guard let start = date(first), let end = date(second) else { return nil }
        return calendar.dateComponents([.day], from: start, to: end).day
    }

    /// A real calendar day, written `yyyy-MM-dd`, inside the years the counts are willing to store.
    public static func isDay(_ value: String) -> Bool {
        let parts = value.split(separator: "-")
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              (2024...2100).contains(year) else { return false }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day)) else { return false }
        let back = calendar.dateComponents([.year, .month, .day], from: date)
        return back.year == year && back.month == month && back.day == day
    }

    /// Lessons the queue will attach to `lesson_completed`. Wider than today's curriculum, still bounded.
    public static let lessonRange = 1...64
}

public enum FunnelEndpoint {
    /// The ingest URL, or nil when the setting is empty or not HTTPS. Empty means sending is off.
    public static func url(from raw: String?) -> URL? {
        let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty,
              let url = URL(string: trimmed),
              url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty else { return nil }
        return url
    }
}

/// One stored count, already normalised. Absent lesson and source are omitted from the JSON.
public struct FunnelRecord: Codable, Equatable, Sendable {
    public var name: String
    public var version: String
    public var region: String
    public var lang: String
    public var env: String
    public var day: String
    public var lesson: Int?
    public var source: String?

    public init(
        name: String, version: String, region: String, lang: String, env: String, day: String,
        lesson: Int?, source: String?
    ) {
        self.name = name
        self.version = version
        self.region = region
        self.lang = lang
        self.env = env
        self.day = day
        self.lesson = lesson
        self.source = source
    }

    enum CodingKeys: String, CodingKey {
        case name, version, region, lang, env, day, lesson, source
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(version, forKey: .version)
        try container.encode(region, forKey: .region)
        try container.encode(lang, forKey: .lang)
        try container.encode(env, forKey: .env)
        try container.encode(day, forKey: .day)
        try container.encodeIfPresent(lesson, forKey: .lesson)
        try container.encodeIfPresent(source, forKey: .source)
    }
}

public enum FunnelEncoding {
    /// `{"events":[...]}`. Keys are sorted so a test can read them back.
    public static func data(events: [FunnelRecord]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(Body(events: events))
    }

    private struct Body: Encodable {
        var events: [FunnelRecord]
    }
}

/// What this install has already counted, plus the events still waiting to be sent.
/// Kept on the device only. Nothing in here is an identifier, and it is not copied to iCloud.
public struct FunnelMemory: Codable, Equatable, Sendable {
    public var firstLaunch = false
    public var appOpenDay: String?
    public var onboarding = false
    public var freeLimit = false
    public var lessons: [Int] = []
    /// Optional, so a memory saved by an older version still decodes (a failed decode would count a first launch again).
    /// Paywall sources this install has reported: a paywall counts once per person and source, not per opening.
    public var paywallSources: [String]?
    /// Whether this install has tapped Buy: counted once per person; the outcomes are counted every time.
    public var buyTapped: Bool?
    /// "lesson:step" pairs already reported.
    public var steps: [String]?
    /// Onboarding screens already reported.
    public var onboardingSteps: [String]?
    /// Whether this install has reported its reason: once per person.
    public var reason: Bool?
    /// Storefront notes this install has reported: once per person and note.
    public var storefrontNotes: [String]?
    /// The UTC day `first_launch` was counted on (from 1.1.2). Stays on the device; only `returned` is derived from it.
    public var firstDay: String?
    /// `FunnelReturn` keys already reported.
    public var returns: [String]?
    public var pending: [FunnelRecord] = []

    public init() {}
}

public struct FunnelContext: Equatable, Sendable {
    public var version: String
    public var region: String?
    public var language: String?
    public var env: String
    public var day: String

    public init(version: String, region: String?, language: String?, env: String, day: String) {
        self.version = version
        self.region = region
        self.language = language
        self.env = env
        self.day = day
    }
}

public protocol FunnelStoring: Sendable {
    func load() -> FunnelMemory
    func save(_ memory: FunnelMemory)
}

public struct UserDefaultsFunnelStore: FunnelStoring, Sendable {
    private let suiteName: String?
    private let key: String

    public init(suiteName: String? = nil, key: String = "kartuli.funnel.v1") {
        self.suiteName = suiteName
        self.key = key
    }

    public func load() -> FunnelMemory {
        guard let data = defaults.data(forKey: key),
              let memory = try? JSONDecoder().decode(FunnelMemory.self, from: data) else { return FunnelMemory() }
        return memory
    }

    public func save(_ memory: FunnelMemory) {
        guard let data = try? JSONEncoder().encode(memory) else { return }
        defaults.set(data, forKey: key)
    }

    private var defaults: UserDefaults {
        if let suiteName, let suite = UserDefaults(suiteName: suiteName) { return suite }
        return .standard
    }
}

public enum FunnelSendResult: Equatable, Sendable {
    /// The server accepted the batch (including a batch it chose to ignore). Drop it.
    case accepted
    /// The body was refused and will never be accepted. Drop it.
    case rejected
    /// Network, or the server asked us to try later. Keep the batch.
    case retry
}

public protocol FunnelTransport: Sendable {
    func send(_ body: Data, to endpoint: URL) async -> FunnelSendResult
}

/// Queues events on device and posts them when it can. Recording never throws.
/// `first_launch`, `onboarding_done`, `free_limit_reached` and each lesson number are kept once
/// per install. `app_open` is kept once per UTC day. The other events are kept every time.
public actor FunnelLog {
    public static let pendingCap = 50
    public static let batchLimit = 20

    private let endpoint: URL?
    private let enabled: Bool
    private let context: @Sendable () -> FunnelContext
    private let store: any FunnelStoring
    private let transport: any FunnelTransport
    private var memory: FunnelMemory
    private var flushing = false

    public init(
        endpoint: URL?,
        enabled: Bool,
        context: @escaping @Sendable () -> FunnelContext,
        store: any FunnelStoring,
        transport: any FunnelTransport
    ) {
        self.endpoint = endpoint
        self.enabled = enabled
        self.context = context
        self.store = store
        self.transport = transport
        self.memory = store.load()
    }

    /// An install that had progress before it was ever counted (an update from a version without counts, or a
    /// reinstall): takes the first launch as counted, so `first_launch` means new learners only.
    public func markKnownInstall() {
        guard enabled, endpoint != nil, !memory.firstLaunch else { return }
        memory.firstLaunch = true
        store.save(memory)
    }

    public func record(_ event: FunnelEvent) async {
        guard enabled, endpoint != nil else { return }
        guard memory.pending.count < Self.pendingCap else { return }
        guard let record = Self.make(event, context: context(), memory: &memory) else { return }
        memory.pending.append(record)
        store.save(memory)
        await flush()
    }

    public func flush() async {
        guard enabled, let endpoint, !flushing else { return }
        flushing = true
        defer { flushing = false }
        while !memory.pending.isEmpty {
            let batch = Array(memory.pending.prefix(Self.batchLimit))
            let body: Data
            do {
                body = try FunnelEncoding.data(events: batch)
            } catch {
                return
            }
            let result = await transport.send(body, to: endpoint)
            // A record that arrived while this post was in flight sits after the batch.
            guard memory.pending.starts(with: batch) else { return }
            switch result {
            case .accepted, .rejected:
                memory.pending.removeFirst(batch.count)
                store.save(memory)
            case .retry:
                return
            }
        }
    }

    private static func make(_ event: FunnelEvent, context: FunnelContext, memory: inout FunnelMemory) -> FunnelRecord? {
        guard FunnelEvent.allowedNames.contains(event.name),
              let env = FunnelDimensions.env(context.env),
              FunnelDimensions.isDay(context.day) else { return nil }

        let lesson: Int?
        let source: String?
        switch event.name {
        case "first_launch":
            if memory.firstLaunch { return nil }
            memory.firstLaunch = true
            memory.firstDay = context.day
            lesson = nil
            source = nil
        case "returned":
            guard let first = memory.firstDay,
                  let days = FunnelDimensions.days(from: first, to: context.day),
                  let key = FunnelReturn.key(daysAfterFirstLaunch: days),
                  !(memory.returns ?? []).contains(key) else { return nil }
            memory.returns = (memory.returns ?? []) + [key]
            lesson = nil
            source = key
        case "app_open":
            if memory.appOpenDay == context.day { return nil }
            memory.appOpenDay = context.day
            lesson = nil
            source = nil
        case "onboarding_done":
            if memory.onboarding { return nil }
            memory.onboarding = true
            lesson = nil
            source = nil
        case "free_limit_reached":
            if memory.freeLimit { return nil }
            memory.freeLimit = true
            lesson = nil
            source = nil
        case "lesson_completed":
            guard let number = event.lesson, FunnelDimensions.lessonRange.contains(number) else { return nil }
            if memory.lessons.contains(number) { return nil }
            memory.lessons.append(number)
            lesson = number
            source = nil
        case "paywall_shown":
            guard let raw = event.source, FunnelSource.allowed.contains(raw) else { return nil }
            if (memory.paywallSources ?? []).contains(raw) { return nil }
            memory.paywallSources = (memory.paywallSources ?? []) + [raw]
            lesson = nil
            source = raw
        case "buy_tapped":
            if memory.buyTapped == true { return nil }
            memory.buyTapped = true
            lesson = nil
            source = nil
        case "lesson_step":
            guard let number = event.lesson, FunnelStep.lessons.contains(number),
                  let key = event.source, FunnelStep.isValid(key) else { return nil }
            let mark = "\(number):\(key)"
            if (memory.steps ?? []).contains(mark) { return nil }
            memory.steps = (memory.steps ?? []) + [mark]
            lesson = number
            source = key
        case "onboarding_step":
            guard let screen = event.source, FunnelOnboarding.allowed.contains(screen) else { return nil }
            if (memory.onboardingSteps ?? []).contains(screen) { return nil }
            memory.onboardingSteps = (memory.onboardingSteps ?? []) + [screen]
            lesson = nil
            source = screen
        case "purchase_error":
            // Counted every time, like the other purchase outcomes.
            guard let kind = event.source, FunnelPurchaseError.allowed.contains(kind) else { return nil }
            lesson = nil
            source = kind
        case "storefront_note":
            guard let key = event.source, StorefrontNote.keys.contains(key) else { return nil }
            if (memory.storefrontNotes ?? []).contains(key) { return nil }
            memory.storefrontNotes = (memory.storefrontNotes ?? []) + [key]
            lesson = nil
            source = key
        case "reason_picked":
            guard let key = event.source, FunnelReason.allowed.contains(key) else { return nil }
            if memory.reason == true { return nil }
            memory.reason = true
            lesson = nil
            source = key
        default:
            lesson = nil
            source = nil
        }

        return FunnelRecord(
            name: event.name,
            version: FunnelDimensions.version(context.version),
            region: FunnelDimensions.region(context.region),
            lang: FunnelDimensions.language(context.language),
            env: env,
            day: context.day,
            lesson: lesson,
            source: source
        )
    }
}
