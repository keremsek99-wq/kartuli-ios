import Foundation
import KartuliKit

/// Anonymous funnel counts. Sending is off when `KartuliFunnelEndpoint` is empty, and a DEBUG
/// build sends nothing unless `KartuliFunnelDebug` is true or the `kartuli.funnel.debug` default is set.
/// TestFlight installs are marked `env=testflight`; a debug build that opts in is marked `env=debug`.
enum Telemetry {
    static func record(_ event: FunnelEvent) {
        Task { await log.record(event) }
    }

    /// First launch of this install, at most one open per UTC day, and a return on a later day. Each no-ops once
    /// counted. `known`: the app started with progress already there, so this is an update, not a first launch.
    static func noteActive(known: Bool) {
        Task {
            if known { await log.markKnownInstall() }
            await log.record(.firstLaunch)
            await log.record(.appOpen)
            await log.record(.returned)
        }
    }

    private static let log: FunnelLog = {
        let endpoint = FunnelEndpoint.url(from: Bundle.main.object(forInfoDictionaryKey: "KartuliFunnelEndpoint") as? String)
        return FunnelLog(
            endpoint: endpoint,
            enabled: endpoint != nil && sendingAllowed,
            context: { context() },
            store: UserDefaultsFunnelStore(),
            transport: URLSessionFunnelTransport()
        )
    }()

    private static var sendingAllowed: Bool {
        #if DEBUG
        let fromPlist = (Bundle.main.object(forInfoDictionaryKey: "KartuliFunnelDebug") as? Bool) == true
        return fromPlist || UserDefaults.standard.bool(forKey: "kartuli.funnel.debug")
        #else
        return true
        #endif
    }

    private static func context() -> FunnelContext {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        #if DEBUG
        // A debugger or the screenshot run. Kept out of the App Store and TestFlight totals.
        let distribution = "debug"
        #else
        // Same signal Build.isTester uses for TestFlight: a sandbox receipt. App Store installs do not have one.
        let sandbox = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        let distribution = sandbox ? "testflight" : "appstore"
        #endif
        return FunnelContext(
            version: version,
            region: Locale.current.region?.identifier,
            language: Bundle.main.preferredLocalizations.first,
            env: distribution,
            day: FunnelDimensions.utcDay(Date())
        )
    }
}

private struct URLSessionFunnelTransport: FunnelTransport {
    func send(_ body: Data, to endpoint: URL) async -> FunnelSendResult {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        request.timeoutInterval = 15
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return .retry }
            if (200..<300).contains(http.statusCode) { return .accepted }
            // A refused body will never succeed; a busy or broken server might.
            if http.statusCode == 429 || (500..<600).contains(http.statusCode) { return .retry }
            return .rejected
        } catch {
            return .retry
        }
    }
}
