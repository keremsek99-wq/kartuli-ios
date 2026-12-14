import SwiftUI
import KartuliKit

/// One price, one payment, said plainly. No timer, no fake discount, and the way out is always visible.
struct PaywallView: View {
    /// lesson, phrase, sign, or profile: which part of the app opened this sheet.
    var source: String = FunnelSource.lesson
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var restoring = false
    @State private var counted = false

    var body: some View {
        let store = model.store
        let offer = Access.offer
        let glyphs = Array(model.nameGlyphs.prefix(12))
        let dark = glyphs.filter { !model.ownedLetters.contains($0) }.count
        ZStack {
            Palette.night.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    HStack {
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Palette.muted)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Close")
                    }
                    if !glyphs.isEmpty {
                        let width: CGFloat = glyphs.count > 7 ? 30 : 42
                        HStack(spacing: 6) {
                            ForEach(Array(glyphs.enumerated()), id: \.offset) { _, glyph in
                                let lit = model.ownedLetters.contains(glyph)
                                Text(glyph)
                                    .font(Typo.georgian(width * 0.68))
                                    .foregroundStyle(lit ? Palette.night : Palette.locked)
                                    .frame(width: width, height: width * 1.32)
                                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(lit ? Palette.amber : Palette.raised))
                            }
                        }
                    }
                    Text(dark == 0 ? "Read all of Georgian" : (dark == 1 ? "One letter of your name is still dark" : "\(dark) letters of your name are still dark"))
                        .font(Typo.display(28))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("The first \(Access.freeLessons) lessons are yours for good. One payment opens the rest.")
                        .font(Typo.label(15, weight: .medium))
                        .foregroundStyle(Palette.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 14) {
                        line("\(offer.letters) more letters", "the whole alphabet, 33 in all", Palette.amber)
                        line("\(offer.words) more words", "food, numbers, greetings, town, directions, shopping, transport, people", Palette.vine)
                        line("\(offer.sentences) more sentences", "ask where, say what you want", Palette.sky)
                        line("\(offer.signRounds) street-sign rounds", "read ten signs in a row", Palette.pomegranate)
                        line("Every qvevri", "all of it comes back through the cellar", Palette.violet)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Palette.cellar))

                    action(store)

                    RestorePurchaseButton(busy: $restoring) { dismiss() }
                }
                .padding(24)
            }
            .foregroundStyle(Palette.text)
        }
        .onChange(of: model.isPremium) { _, unlocked in
            // After a restore the paywall closes once the learner has read that it worked.
            if unlocked && !restoring { dismiss() }
        }
        .task {
            if store.product == nil { await store.loadProduct() }
        }
        .onAppear {
            guard !counted else { return }
            counted = true
            Telemetry.record(.paywallShown(source))
        }
    }

    @ViewBuilder private func action(_ store: Store) -> some View {
        switch store.phase {
        case .loading:
            ProgressView()
                .tint(Palette.amber)
                .frame(height: 66)
        case .unavailable:
            VStack(spacing: 10) {
                Text("The store cannot be reached right now.")
                    .font(Typo.display(16))
                    .foregroundStyle(Palette.muted)
                    .multilineTextAlignment(.center)
                PrimaryButton(title: "Try again") {
                    Task { await store.loadProduct() }
                }
            }
        case .pending:
            Text("Waiting for approval. Everything opens by itself once the purchase is approved.")
                .font(Typo.display(16))
                .foregroundStyle(Palette.amber)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        default:
            VStack(spacing: 10) {
                if case .failed(let message) = store.phase {
                    Text(verbatim: message)
                        .font(Typo.label(14))
                        .foregroundStyle(Palette.pomegranate)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                PrimaryButton(
                    title: store.phase == .purchasing ? "One moment…" : "Unlock everything · \(store.product?.displayPrice ?? "")",
                    enabled: store.phase != .purchasing && store.product != nil
                ) {
                    Task { await store.buy() }
                }
                Text("One payment. No subscription, nothing to cancel.")
                    .font(Typo.label(13))
                    .foregroundStyle(Palette.muted)
            }
        }
    }

    private func line(_ title: LocalizedStringKey, _ detail: LocalizedStringKey, _ ink: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(ink)
                .frame(width: 10, height: 10)
                .padding(.top, 6)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(Typo.display(17))
                Text(detail)
                    .font(Typo.label(13))
                    .foregroundStyle(Palette.muted)
            }
        }
    }
}
