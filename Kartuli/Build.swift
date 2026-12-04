import Foundation

/// Where this copy of the app came from.
/// Tester shortcuts (fast rest, unlocked content) exist only in debug and TestFlight builds, never in an App Store install.
enum Build {
    static let isTester: Bool = {
        #if DEBUG
        return true
        #else
        // TestFlight installs carry a sandbox receipt; App Store installs do not.
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }()
}
