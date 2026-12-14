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

    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            // Purchases approved later (Ask to Buy, another device) arrive here.
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self?.refreshOwned()
                }
            }
        }
        Task { await start() }
    }

    private func start() async {
        await refreshOwned()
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
                    phase = .ready
                    Telemetry.record(.purchaseSuccess)
                } else {
                    phase = .failed(String(localized: "The purchase could not be verified."))
                    Telemetry.record(.purchaseFailed)
                }
            case .pending:
                phase = .pending
            case .userCancelled:
                phase = .ready
                Telemetry.record(.purchaseCancelled)
            @unknown default:
                phase = .ready
            }
        } catch {
            phase = .failed(String(localized: "The purchase did not go through. You have not been charged."))
            Telemetry.record(.purchaseFailed)
        }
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
