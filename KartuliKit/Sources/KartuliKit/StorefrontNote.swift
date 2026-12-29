import Foundation

/// A short note for an App Store storefront where the purchase cannot be paid the usual way, shown on the paywall
/// only in that storefront. It is written in the storefront's language whatever language the app is in, because it
/// is about that country's App Store, not about the app. It never points anywhere outside the App Store.
public struct StorefrontNote: Equatable, Sendable {
    /// ISO 3166-1 alpha-3 code, as StoreKit's `Storefront.countryCode` gives it.
    public let storefront: String
    /// The `source` that `storefront_note` carries for this note.
    public let key: String
    /// BCP 47 language of the text.
    public let language: String
    public let lead: String
    public let body: String

    /// Since 01.04.2026 Apple takes no new payments in the Russia storefront; an Apple Account balance can still
    /// be spent (support.apple.com/126891). The button stays: a learner with a balance can still buy.
    public static let russia = StorefrontNote(
        storefront: "RUS",
        key: "rus",
        language: "ru",
        lead: "App Store в России сейчас не принимает новые платежи.",
        body: "Купить Kartuli Full можно, только если на балансе Apple Account есть средства."
    )

    public static let all: [StorefrontNote] = [russia]

    /// The `storefront_note` sources the funnel accepts.
    public static let keys: Set<String> = Set(all.map(\.key))

    /// The note for a storefront, or nil for every storefront that pays as usual (and while StoreKit has not answered).
    public static func note(for countryCode: String?) -> StorefrontNote? {
        guard let code = countryCode?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(), !code.isEmpty else { return nil }
        return all.first { $0.storefront == code }
    }
}
