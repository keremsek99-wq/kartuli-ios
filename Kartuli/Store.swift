import StoreKit
import KartuliKit

/// The one-time purchase that unlocks everything past the free lessons. StoreKit 2, no server.
@MainActor
final class Store: ObservableObject {
    enum Phase: Equatable {
        case loading
        case ready
        case unavailable
        case purchasing
        case pending
        case failed(String)
    }

    @Published private(set) var product: Product?
    @Published private(set) var owned = false
    @Published private(set) var phase: Phase = .loading
    /// The App Store country of the account (ISO 3166-1 alpha-3, "RUS"), or nil until StoreKit answers.
    /// Not the Settings region: the storefront decides how a purchase is paid.
    @Published private(set) var storefront: String?

    private var updates: Task<Void, Never>?
    private var storefrontUpdates: Task<Void, Never>?

    /// Set when a purchase went on hold, so its later approval is counted as the purchase it is.
    /// Kept across launches: Ask to Buy can be approved days later.
    private static let pendingKey = "kvi.purchasePending"
    private var awaitingApproval: Bool {
        get { UserDefaults.standard.bool(forKey: Self.pendingKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.pendingKey) }
    }

    init() {
        updates = Task { [weak self] in
            // Purchases approved later (Ask to Buy, another device) arrive here.
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self?.approved(transaction)
                }
            }
        }
        storefrontUpdates = Task { [weak self] in
            // Signing in to an account of another country changes the storefront while the app runs.
            for await front in Storefront.updates {
                await self?.setStorefront(front.countryCode)
            }
        }
        Task { await start() }
    }

    private func setStorefront(_ code: String) async {
        #if DEBUG
        if Self.demoStorefront != nil { return }
        #endif
        storefront = code
    }

    #if DEBUG
    /// `-demoStorefront RUS`: the storefront for screenshots of the storefront note. Not in a Release build.
    private static var demoStorefront: String? { UserDefaults.standard.string(forKey: "demoStorefront") }
    #endif

    func loadStorefront() async {
        #if DEBUG
        if let demo = Self.demoStorefront {
            storefront = demo
            return
        }
        #endif
        storefront = await Storefront.current?.countryCode
    }

    /// A transaction that arrived outside `buy()`: count it as a purchase only when it ends a hold from this install,
    /// so restores and other devices are not counted twice.
    private func approved(_ transaction: Transaction) async {
        await refreshOwned()
        guard transaction.productID == Access.productID, transaction.revocationDate == nil, awaitingApproval else { return }
        awaitingApproval = false
        if phase == .pending { phase = .ready }
        Telemetry.record(.purchaseSuccess)
    }

    private func start() async {
        await refreshOwned()
        await loadStorefront()
        await loadProduct()
    }

    func loadProduct() async {
        if product == nil { phase = .loading }
        do {
            let found = try await Product.products(for: [Access.productID])
            product = found.first
            phase = found.isEmpty ? .unavailable : .ready
        } catch {
            phase = .unavailable
        }
    }

    func refreshOwned() async {
        var has = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               transaction.productID == Access.productID,
               transaction.revocationDate == nil {
                has = true
            }
        }
        owned = has
    }

    func buy() async {
        guard let product, phase != .purchasing else { return }
        Telemetry.record(.buyTapped)
        phase = .purchasing
        do {
            switch try await product.purchase() {
            case .success(let result):
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await refreshOwned()
                    awaitingApproval = false
                    phase = .ready
                    Telemetry.record(.purchaseSuccess)
                } else {
                    phase = .failed(String(localized: "The purchase could not be verified."))
                    failed(FunnelPurchaseError.verification)
                }
            case .pending:
                // On hold, not failed: the approval arrives through Transaction.updates.
                phase = .pending
                awaitingApproval = true
                Telemetry.record(.purchasePending)
            case .userCancelled:
                phase = .ready
                Telemetry.record(.purchaseCancelled)
            @unknown default:
                phase = .ready
                failed(FunnelPurchaseError.other)
            }
        } catch StoreKitError.userCancelled {
            // Some cancellations arrive as an error rather than as .userCancelled: they are still the learner's choice.
            phase = .ready
            Telemetry.record(.purchaseCancelled)
        } catch {
            phase = .failed(String(localized: "The purchase did not go through. You have not been charged."))
            failed(Self.kind(of: error))
        }
    }

    /// `purchase_failed` stays the total; `purchase_error` says which kind, for a server that knows it.
    private func failed(_ kind: String) {
        Telemetry.record(.purchaseFailed)
        Telemetry.record(.purchaseError(kind))
    }

    /// The kind of a purchase error, coarse enough to say nothing about the person or the device.
    nonisolated static func kind(of error: Error) -> String {
        if let error = error as? StoreKitError {
            switch error {
            case .networkError: return FunnelPurchaseError.network
            case .notAvailableInStorefront: return FunnelPurchaseError.unavailable
            case .systemError: return FunnelPurchaseError.system
            default: return FunnelPurchaseError.other
            }
        }
        if let error = error as? Product.PurchaseError {
            switch error {
            case .purchaseNotAllowed: return FunnelPurchaseError.notAllowed
            case .productUnavailable: return FunnelPurchaseError.unavailable
            default: return FunnelPurchaseError.other
            }
        }
        if (error as NSError).domain == NSURLErrorDomain { return FunnelPurchaseError.network }
        return FunnelPurchaseError.other
    }

    enum RestoreOutcome: Equatable {
        case restored
        case notFound
        case failed
        /// The learner closed the App Store sign-in; nothing to say.
        case cancelled
    }

    /// Restore on a new device or after reinstalling, and say what happened so the learner is never left guessing.
    func restore() async -> RestoreOutcome {
        var outcome: RestoreOutcome
        do {
            try await AppStore.sync()
            await refreshOwned()
            outcome = owned ? .restored : .notFound
        } catch StoreKitError.userCancelled {
            await refreshOwned()
            outcome = owned ? .restored : .cancelled
        } catch {
            await refreshOwned()
            outcome = owned ? .restored : .failed
        }
        if phase == .purchasing || phase == .pending { phase = product == nil ? .unavailable : .ready }
        return outcome
    }
}
