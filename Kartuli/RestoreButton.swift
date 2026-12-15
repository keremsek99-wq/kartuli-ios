import SwiftUI

/// "Restore a purchase", with an answer at the end: restored, not found, or the store could not be reached.
/// Used on the paywall and in Profile.
struct RestorePurchaseButton: View {
    @EnvironmentObject private var model: AppModel
    /// True from the tap until the learner has read the answer, so a paywall does not close underneath it.
    @Binding var busy: Bool
    var onRestored: () -> Void = {}

    @State private var working = false
    @State private var presented = false
    /// Kept after the alert closes, so its text does not change while it animates away.
    @State private var outcome: Store.RestoreOutcome?

    init(busy: Binding<Bool> = .constant(false), onRestored: @escaping () -> Void = {}) {
        _busy = busy
        self.onRestored = onRestored
    }

    var body: some View {
        Button {
            Telemetry.record(.restoreTapped)
            busy = true
            working = true
            Task {
                let result = await model.store.restore()
                if result == .restored { Telemetry.record(.restoreSuccess) }
                working = false
                if result == .cancelled {
                    busy = false
                } else {
                    outcome = result
                    presented = true
                }
            }
        } label: {
            HStack(spacing: 8) {
                if working {
                    ProgressView()
                        .tint(Palette.muted)
                }
                Text(working ? "Checking your purchases…" : "Restore a purchase")
            }
            .font(Typo.display(15))
            .foregroundStyle(Palette.muted)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
        }
        .buttonStyle(.plain)
        .disabled(working)
        .alert(title, isPresented: $presented) {
            Button("OK") {
                busy = false
                if outcome == .restored { onRestored() }
            }
        } message: {
            Text(message)
        }
    }

    private var title: Text {
        switch outcome {
        case .restored: return Text("Purchase restored")
        case .notFound: return Text("No purchase found")
        default: return Text("Could not restore")
        }
    }

    private var message: LocalizedStringKey {
        switch outcome {
        case .restored: return "Everything is unlocked again on this device."
        case .notFound: return "This Apple Account has no Kartuli Full purchase. If you bought it with another account, sign in with that one and try again."
        default: return "The App Store could not be reached. Check your connection and try again."
        }
    }
}
