import XCTest
@testable import KartuliKit

final class FunnelTests: XCTestCase {
    func testAllowedNamesAreTheFunnelAndNothingElse() {
        XCTAssertEqual(
            FunnelEvent.allowedNames,
            [
                "first_launch", "app_open", "onboarding_done", "lesson_completed", "free_limit_reached",
                "paywall_shown", "buy_tapped", "purchase_success", "purchase_failed", "purchase_cancelled",
                "name_card_created", "name_card_shared",
                "restore_tapped", "restore_success", "lesson_step", "onboarding_step", "reason_picked",
                "purchase_pending", "purchase_error", "storefront_note", "returned"
            ]
        )
        XCTAssertEqual(StorefrontNote.keys, ["rus"])
        XCTAssertEqual(FunnelPurchaseError.allowed, ["verification", "network", "not_allowed", "unavailable", "system", "other"])
        XCTAssertEqual(FunnelSource.allowed, ["lesson", "phrase", "sign", "profile", "plan", "say", "limit"])
        XCTAssertEqual(FunnelOnboarding.allowed, ["welcome", "name"])
        XCTAssertEqual(FunnelReason.allowed, ["family", "travel", "roots", "script", "unchosen"])
    }

    func testPurchaseOutcomesKeepTheirKindAndAreCountedEveryTime() async {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.record(.purchasePending)
        await harness.log.record(.purchasePending)
        await harness.log.record(.purchaseFailed)
        await harness.log.record(.purchaseError(FunnelPurchaseError.network))
        await harness.log.record(.purchaseError(FunnelPurchaseError.network))
        await harness.log.record(.purchaseError("card_declined"))
        await harness.log.record(FunnelEvent(name: "purchase_error"))
        await harness.log.record(.purchaseCancelled)

        XCTAssertEqual(harness.store.memory.pending.map(\.name), [
            "purchase_pending", "purchase_pending", "purchase_failed", "purchase_error", "purchase_error", "purchase_cancelled"
        ])
        XCTAssertEqual(harness.store.memory.pending.map(\.source), [nil, nil, nil, "network", "network", nil])
        XCTAssertEqual(harness.store.memory.pending.map(\.lesson), [nil, nil, nil, nil, nil, nil])
    }

    func testReturnsAreCountedOncePerWindowAfterACountedFirstLaunch() async {
        let harness = Harness()
        harness.transport.result = .retry
        harness.day = "2026-12-30"
        await harness.log.record(.returned) // nothing to return from yet
        await harness.log.record(.firstLaunch)
        await harness.log.record(.returned) // same day
        for day in ["2026-12-31", "2026-12-31", "2027-01-01", "2027-01-06", "2027-01-07", "2027-02-01"] {
            harness.day = day
            await harness.log.record(.returned)
        }
        XCTAssertEqual(harness.store.memory.pending.map(\.name), ["first_launch", "returned", "returned"])
        XCTAssertEqual(harness.store.memory.pending.map(\.source), [nil, "d1", "d2_7"])
        XCTAssertEqual(harness.store.memory.pending.map(\.day), ["2026-12-30", "2026-12-31", "2027-01-01"])
        XCTAssertEqual(FunnelReturn.allowed, ["d1", "d2_7"])
        XCTAssertNil(FunnelReturn.key(daysAfterFirstLaunch: 0))
        XCTAssertNil(FunnelReturn.key(daysAfterFirstLaunch: 8))
    }

    func testAnUpdatedInstallIsNotAFirstLaunchOrAReturn() async {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.markKnownInstall()
        await harness.log.record(.firstLaunch)
        await harness.log.record(.appOpen)
        harness.day = "2026-12-15"
        await harness.log.record(.returned)
        XCTAssertEqual(harness.store.memory.pending.map(\.name), ["app_open"])
    }

    func testAKnownInstallKeepsAFirstDayAlreadyCounted() async {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.record(.firstLaunch)
        await harness.log.markKnownInstall()
        harness.day = "2026-12-15"
        await harness.log.record(.returned)
        XCTAssertEqual(harness.store.memory.pending.map(\.source), [nil, "d1"])
    }

    func testTheStorefrontNoteIsOncePerInstallAndKeepsOnlyItsKey() async {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.record(.storefrontNote(StorefrontNote.russia.key))
        await harness.log.record(.storefrontNote(StorefrontNote.russia.key))
        await harness.log.record(.storefrontNote("usa"))
        await harness.log.record(.storefrontNote("RUS"))
        await harness.log.record(FunnelEvent(name: "storefront_note"))

        XCTAssertEqual(harness.store.memory.pending.map(\.name), ["storefront_note"])
        XCTAssertEqual(harness.store.memory.pending.map(\.source), ["rus"])
        XCTAssertEqual(harness.store.memory.pending.map(\.lesson), [nil])
        XCTAssertEqual(harness.store.memory.storefrontNotes, ["rus"])
    }

    func testNameCardsAreCountedEveryTimeAndCarryNothingElse() async {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.record(.nameCardCreated)
        await harness.log.record(.nameCardCreated)
        await harness.log.record(FunnelEvent(name: "name_card_shared", lesson: 1, source: "Nino"))
        XCTAssertEqual(harness.store.memory.pending.map(\.name), ["name_card_created", "name_card_created", "name_card_shared"])
        XCTAssertEqual(harness.store.memory.pending.map(\.lesson), [nil, nil, nil])
        XCTAssertEqual(harness.store.memory.pending.map(\.source), [nil, nil, nil])
    }

    func testOnboardingScreensAreOncePerInstallAndTheReasonOnce() async {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.record(.onboardingStep(FunnelOnboarding.welcome))
        await harness.log.record(.onboardingStep(FunnelOnboarding.welcome))
        await harness.log.record(.onboardingStep(FunnelOnboarding.name))
        await harness.log.record(.onboardingStep("why"))
        await harness.log.record(FunnelEvent(name: "onboarding_step"))
        await harness.log.record(FunnelEvent(name: "onboarding_step", lesson: 1, source: "name"))
        await harness.log.record(.reasonPicked("tourism"))
        await harness.log.record(.reasonPicked(FunnelReason.key(.roots)))
        await harness.log.record(.reasonPicked(FunnelReason.unchosen))

        XCTAssertEqual(harness.store.memory.pending.map(\.name), ["onboarding_step", "onboarding_step", "reason_picked"])
        XCTAssertEqual(harness.store.memory.pending.map(\.source), ["welcome", "name", "roots"])
        XCTAssertEqual(harness.store.memory.pending.map(\.lesson), [nil, nil, nil])
        XCTAssertEqual(harness.store.memory.onboardingSteps, ["welcome", "name"])
        XCTAssertEqual(harness.store.memory.reason, true)
    }

    func testPayloadCarriesOnlyCoarseDimensions() throws {
        let lesson = FunnelRecord(
            name: "lesson_completed", version: "1.0.7", region: "US", lang: "en",
            env: "appstore", day: "2026-12-14", lesson: 2, source: nil
        )
        let paywall = FunnelRecord(
            name: "paywall_shown", version: "1.0.7", region: "US", lang: "en",
            env: "testflight", day: "2026-12-14", lesson: nil, source: "lesson"
        )
        let data = try FunnelEncoding.data(events: [lesson, paywall])
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        let events = json["events"] as! [[String: Any]]

        XCTAssertEqual(Set(json.keys), ["events"])
        XCTAssertEqual(Set(events[0].keys), ["day", "env", "lang", "lesson", "name", "region", "version"])
        XCTAssertEqual(events[0]["lesson"] as? Int, 2)
        XCTAssertNil(events[0]["source"])
        XCTAssertEqual(Set(events[1].keys), ["day", "env", "lang", "name", "region", "source", "version"])
        XCTAssertEqual(events[1]["source"] as? String, "lesson")
        XCTAssertEqual(events[1]["env"] as? String, "testflight")

        let text = String(decoding: data, as: UTF8.self).lowercased()
        for banned in ["idfa", "idfv", "uuid", "device", "advertising", "fingerprint", "user_id", "userid"] {
            XCTAssertFalse(text.contains(banned), banned)
        }
    }

    func testDimensionsAreCoarseAndEnvIsOnlyTheKnownSet() {
        XCTAssertEqual(FunnelDimensions.region("us"), "US")
        XCTAssertEqual(FunnelDimensions.region("TR"), "TR")
        XCTAssertEqual(FunnelDimensions.region("USA"), "ZZ")
        XCTAssertEqual(FunnelDimensions.region(nil), "ZZ")
        XCTAssertEqual(FunnelDimensions.region(""), "ZZ")

        XCTAssertEqual(FunnelDimensions.language("tr-TR"), "tr")
        XCTAssertEqual(FunnelDimensions.language("EN"), "en")
        XCTAssertEqual(FunnelDimensions.language("zh-Hans"), "zh")
        XCTAssertEqual(FunnelDimensions.language(""), "und")
        XCTAssertEqual(FunnelDimensions.language(nil), "und")

        XCTAssertEqual(FunnelDimensions.version("1.0.8"), "1.0.8")
        XCTAssertEqual(FunnelDimensions.version(" 1.0.8 (1) "), "1.0.81")
        XCTAssertEqual(FunnelDimensions.version(""), "0")

        XCTAssertEqual(FunnelDimensions.env("appstore"), "appstore")
        XCTAssertEqual(FunnelDimensions.env("testflight"), "testflight")
        XCTAssertEqual(FunnelDimensions.env("debug"), "debug")
        XCTAssertNil(FunnelDimensions.env("AppStore"))
        XCTAssertNil(FunnelDimensions.env("sandbox"))

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 23))!
        XCTAssertEqual(FunnelDimensions.utcDay(date), "2026-12-14")
        XCTAssertTrue(FunnelDimensions.isDay("2026-12-14"))
        XCTAssertFalse(FunnelDimensions.isDay("2026-13-01"))
        XCTAssertFalse(FunnelDimensions.isDay("14-12-2026"))
    }

    func testEndpointMustBeHTTPSAndBlankDisablesSending() {
        XCTAssertNil(FunnelEndpoint.url(from: nil))
        XCTAssertNil(FunnelEndpoint.url(from: ""))
        XCTAssertNil(FunnelEndpoint.url(from: "   "))
        XCTAssertNil(FunnelEndpoint.url(from: "http://counts.example/e"))
        XCTAssertNil(FunnelEndpoint.url(from: "not a url"))
        XCTAssertEqual(FunnelEndpoint.url(from: " https://counts.example/e ")?.absoluteString, "https://counts.example/e")
    }

    func testDisabledOrUnconfiguredLogStoresNothing() async {
        let off = Harness(enabled: false, endpoint: "https://counts.example/e")
        await off.log.record(.firstLaunch)
        XCTAssertTrue(off.store.memory.pending.isEmpty)
        XCTAssertFalse(off.store.memory.firstLaunch)
        XCTAssertTrue(off.transport.sent.isEmpty)

        let unconfigured = Harness(enabled: true, endpoint: nil)
        await unconfigured.log.record(.appOpen)
        XCTAssertTrue(unconfigured.store.memory.pending.isEmpty)
        XCTAssertTrue(unconfigured.transport.sent.isEmpty)
    }

    func testOncePerInstallAndOncePerDay() async {
        let harness = Harness()
        harness.transport.result = .retry

        await harness.log.record(.firstLaunch)
        await harness.log.record(.firstLaunch)
        await harness.log.record(.appOpen)
        await harness.log.record(.appOpen)
        await harness.log.record(.onboardingDone)
        await harness.log.record(.onboardingDone)
        await harness.log.record(.freeLimitReached)
        await harness.log.record(.freeLimitReached)

        XCTAssertEqual(
            harness.store.memory.pending.map(\.name),
            ["first_launch", "app_open", "onboarding_done", "free_limit_reached"]
        )

        harness.day = "2026-12-15"
        await harness.log.record(.appOpen)
        await harness.log.record(.firstLaunch)
        XCTAssertEqual(Array(harness.store.memory.pending.map(\.name).suffix(1)), ["app_open"])
        XCTAssertEqual(harness.store.memory.pending.filter { $0.name == "app_open" }.map(\.day), ["2026-12-14", "2026-12-15"])
    }

    func testLessonCompletionsAreOncePerLessonAndPaywallKeepsItsSource() async {
        let harness = Harness()
        harness.transport.result = .retry

        await harness.log.record(.lessonCompleted(0))
        await harness.log.record(.lessonCompleted(65))
        await harness.log.record(.lessonCompleted(1))
        await harness.log.record(.lessonCompleted(1))
        await harness.log.record(.lessonCompleted(3))
        await harness.log.record(.paywallShown("email"))
        await harness.log.record(.paywallShown(FunnelSource.lesson))
        await harness.log.record(.paywallShown(FunnelSource.profile))
        // The same person opening it again from the same place is not another view.
        await harness.log.record(.paywallShown(FunnelSource.lesson))
        await harness.log.record(.paywallShown(FunnelSource.limit))

        XCTAssertEqual(harness.store.memory.pending.map(\.name), ["lesson_completed", "lesson_completed", "paywall_shown", "paywall_shown", "paywall_shown"])
        XCTAssertEqual(harness.store.memory.pending.map(\.lesson), [1, 3, nil, nil, nil])
        XCTAssertEqual(harness.store.memory.pending.map(\.source), [nil, nil, "lesson", "profile", "limit"])
        XCTAssertEqual(harness.store.memory.lessons, [1, 3])
        XCTAssertEqual(harness.store.memory.paywallSources, ["lesson", "profile", "limit"])
    }

    func testLessonStepsAreOncePerStepAndOnlyInTheFreeLessons() async {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.record(.lessonStep(1, "meet1"))
        await harness.log.record(.lessonStep(1, "meet1"))
        await harness.log.record(.lessonStep(1, "find2"))
        await harness.log.record(.lessonStep(1, "trace"))
        await harness.log.record(.lessonStep(3, "win"))
        await harness.log.record(.lessonStep(4, "meet1"))
        await harness.log.record(.lessonStep(0, "meet1"))
        await harness.log.record(.lessonStep(1, "jump"))
        await harness.log.record(.lessonStep(1, "extra10"))
        await harness.log.record(.lessonStep(1, "meet0"))
        await harness.log.record(FunnelEvent(name: "lesson_step", lesson: 1))

        XCTAssertEqual(harness.store.memory.pending.map(\.name), Array(repeating: "lesson_step", count: 4))
        XCTAssertEqual(harness.store.memory.pending.map(\.lesson), [1, 1, 1, 3])
        XCTAssertEqual(harness.store.memory.pending.map(\.source), ["meet1", "find2", "trace", "win"])
        XCTAssertEqual(harness.store.memory.steps, ["1:meet1", "1:find2", "1:trace", "3:win"])
    }

    func testStepKeysAreAKindWithItsRoundOrAOnceStep() {
        for key in ["meet1", "read2", "find3", "spell9", "match1", "extra2", "warmup", "retry", "ear", "trace", "win"] {
            XCTAssertTrue(FunnelStep.isValid(key), key)
        }
        for key in ["", "meet", "meet0", "meet10", "trace1", "win2", "jump1", "Meet1", "meet-1", "1meet"] {
            XCTAssertFalse(FunnelStep.isValid(key), key)
        }
        XCTAssertEqual(FunnelStep.lessons, 1...Access.freeLessons)
    }

    func testBuyIsOncePerPersonAndPurchaseOutcomesAreCountedEveryTime() async {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.record(.buyTapped)
        await harness.log.record(.purchaseCancelled)
        await harness.log.record(.buyTapped)
        await harness.log.record(.purchaseFailed)
        await harness.log.record(.purchaseSuccess)
        await harness.log.record(.restoreTapped)
        await harness.log.record(.restoreSuccess)

        XCTAssertEqual(
            harness.store.memory.pending.map(\.name),
            ["buy_tapped", "purchase_cancelled", "purchase_failed", "purchase_success", "restore_tapped", "restore_success"]
        )
        XCTAssertEqual(harness.store.memory.buyTapped, true)
        XCTAssertTrue(harness.store.memory.pending.allSatisfy { $0.lesson == nil && $0.source == nil })
    }

    func testUnknownNamesAndBadContextAreDropped() async {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.record(FunnelEvent(name: "screen_view"))
        harness.context.env = "sandbox"
        await harness.log.record(.buyTapped)
        harness.context.env = "appstore"
        harness.context.day = "yesterday"
        await harness.log.record(.buyTapped)
        XCTAssertTrue(harness.store.memory.pending.isEmpty)

        harness.context.day = "2026-12-14"
        harness.context.region = "United States"
        harness.context.language = "english"
        await harness.log.record(.buyTapped)
        XCTAssertEqual(harness.store.memory.pending.first?.region, "ZZ")
        XCTAssertEqual(harness.store.memory.pending.first?.lang, "und")
        XCTAssertEqual(harness.store.memory.pending.first?.version, "1.0.7")
    }

    func testAcceptedFlushClearsTheBatchAndRejectedDropsIt() async throws {
        let harness = Harness()
        harness.transport.result = .accepted
        await harness.log.record(.buyTapped)
        XCTAssertTrue(harness.store.memory.pending.isEmpty)
        XCTAssertEqual(harness.transport.sent.count, 1)
        let sent = try JSONSerialization.jsonObject(with: harness.transport.sent[0]) as! [String: Any]
        let events = sent["events"] as! [[String: Any]]
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0]["name"] as? String, "buy_tapped")
        XCTAssertEqual(events[0]["env"] as? String, "appstore")
        XCTAssertEqual(harness.transport.endpoints, ["https://counts.example/e"])

        harness.transport.result = .rejected
        await harness.log.record(.restoreTapped)
        XCTAssertTrue(harness.store.memory.pending.isEmpty)
        XCTAssertEqual(harness.transport.sent.count, 2)
    }

    func testRetryKeepsTheQueueAndTheNextFlushSendsIt() async throws {
        let harness = Harness()
        harness.transport.result = .retry
        await harness.log.record(.buyTapped)
        XCTAssertEqual(harness.store.memory.pending.map(\.name), ["buy_tapped"])

        harness.transport.result = .accepted
        await harness.log.record(.restoreTapped)
        XCTAssertTrue(harness.store.memory.pending.isEmpty)
        XCTAssertEqual(harness.transport.sent.count, 2)
        let second = try JSONSerialization.jsonObject(with: harness.transport.sent[1]) as! [String: Any]
        let events = second["events"] as! [[String: Any]]
        XCTAssertEqual(events.map { $0["name"] as? String }, ["buy_tapped", "restore_tapped"])
    }

    func testTheQueueStopsGrowingWhenItIsFull() async {
        let harness = Harness()
        harness.transport.result = .retry
        for _ in 0..<(FunnelLog.pendingCap + 5) {
            await harness.log.record(.purchaseCancelled)
        }
        XCTAssertEqual(harness.store.memory.pending.count, FunnelLog.pendingCap)
    }

    func testMemoryRoundTripsThroughUserDefaults() {
        let suite = "kartuli.funnel.tests.\(UUID().uuidString)"
        let store = UserDefaultsFunnelStore(suiteName: suite)
        var memory = FunnelMemory()
        memory.firstLaunch = true
        memory.appOpenDay = "2026-12-14"
        memory.onboarding = true
        memory.freeLimit = true
        memory.lessons = [1, 2, 3]
        memory.paywallSources = ["plan", "lesson"]
        memory.buyTapped = true
        memory.steps = ["1:meet1", "1:win"]
        memory.pending = [
            FunnelRecord(
                name: "paywall_shown", version: "1.0.7", region: "DE", lang: "de",
                env: "appstore", day: "2026-12-14", lesson: nil, source: "profile"
            )
        ]
        store.save(memory)
        XCTAssertEqual(store.load(), memory)
        UserDefaults().removePersistentDomain(forName: suite)
    }

    func testMemorySavedByAnOlderVersionStillLoads() throws {
        // 1.0.9 and 1.1 saved this shape; failing to read it would count a first launch again.
        let old = Data(#"{"firstLaunch":true,"appOpenDay":"2026-12-20","onboarding":true,"freeLimit":false,"lessons":[1],"pending":[]}"#.utf8)
        let memory = try JSONDecoder().decode(FunnelMemory.self, from: old)
        XCTAssertTrue(memory.firstLaunch)
        XCTAssertEqual(memory.lessons, [1])
        XCTAssertNil(memory.paywallSources)
        XCTAssertNil(memory.buyTapped)
        XCTAssertNil(memory.steps)
        XCTAssertNil(memory.storefrontNotes)
    }
}

/// A fixed clock and an in-memory queue, so tests never touch the network or the device.
private final class Harness: @unchecked Sendable {
    let store = MemoryFunnelStore()
    let transport = ScriptedTransport()
    let log: FunnelLog
    var context: FunnelContext
    var day: String {
        get { context.day }
        set { context.day = newValue }
    }

    init(enabled: Bool = true, endpoint: String? = "https://counts.example/e") {
        context = FunnelContext(version: "1.0.7", region: "US", language: "en", env: "appstore", day: "2026-12-14")
        let mirror = ContextMirror()
        log = FunnelLog(
            endpoint: endpoint.flatMap { FunnelEndpoint.url(from: $0) },
            enabled: enabled,
            context: { mirror.current },
            store: store,
            transport: transport
        )
        mirror.owner = self
    }
}

private final class ContextMirror: @unchecked Sendable {
    weak var owner: Harness?
    var current: FunnelContext {
        owner?.context ?? FunnelContext(version: "0", region: nil, language: nil, env: "appstore", day: "2026-12-14")
    }
}

private final class MemoryFunnelStore: FunnelStoring, @unchecked Sendable {
    var memory = FunnelMemory()
    func load() -> FunnelMemory { memory }
    func save(_ memory: FunnelMemory) { self.memory = memory }
}

private final class ScriptedTransport: FunnelTransport, @unchecked Sendable {
    var result: FunnelSendResult = .accepted
    var sent: [Data] = []
    var endpoints: [String] = []

    func send(_ body: Data, to endpoint: URL) async -> FunnelSendResult {
        sent.append(body)
        endpoints.append(endpoint.absoluteString)
        return result
    }
}
