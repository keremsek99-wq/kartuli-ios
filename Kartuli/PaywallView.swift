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
        let talks = Conversations.all
        let talkLines = talks.reduce(0) { $0 + $1.lines.count }
        let dark = glyphs.filter { !model.ownedLetters.contains($0) }.count
        ZStack {
            Palette.night.ignoresSafeArea()
            ScrollView {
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
                    VStack(alignment: .leading, spacing: 8) {
                        Text(verbatim: "KARTULI FULL")
                            .font(Typo.label(12))
                            .tracking(1.5)
                            .foregroundStyle(Palette.rose)
                        Text("Dip the whole string")
                            .font(Typo.display(30))
                            .fixedSize(horizontal: false, vertical: true)
                        // The learner's own name, when it still has letters they cannot read.
                        if !glyphs.isEmpty && dark > 0 {
                            Text(dark == 1 ? "One letter of your name is still dark" : "\(dark) letters of your name are still dark")
                                .font(Typo.display(16))
                                .foregroundStyle(Palette.amber)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Text("The first \(Access.freeLessons) lessons are yours for good. One payment opens the rest.")
                            .font(Typo.label(15, weight: .medium))
                            .foregroundStyle(Palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // What the payment opens comes first, so a small screen shows it before the decoration.
                    VStack(alignment: .leading, spacing: 14) {
                        line("\(offer.letters) more letters", "the whole alphabet, 33 in all", Palette.amber)
                        line("\(offer.words) more words", "food, numbers, greetings, town, directions, shopping, transport, people", Palette.vine)
                        line("\(offer.sentences) more sentences", "ask where, say what you want", Palette.sky)
                        line("\(talks.count) everyday conversations", "\(talkLines) lines: a restaurant, a taxi, a fruit stall, a clothes shop and meeting someone", Palette.rose)
                        line("\(offer.signRounds) street-sign rounds", "read ten signs in a row", Palette.pomegranate)
                        line("Every qvevri", "all of it comes back through the cellar", Palette.violet)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Palette.cellar))

                    stringCard
                }
                .padding(24)
            }
            // The list can run under the price on a small screen: show once that it scrolls.
            .scrollIndicatorsFlash(onAppear: true)
            // The price, the button and Restore stay in view on every screen, a 667-point one included;
            // only the list above them scrolls.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    // Said before the button, not after a purchase that cannot go through.
                    if !model.isPremium, let note = StorefrontNote.note(for: store.storefront) {
                        storefrontNote(note)
                    }
                    action(store)
                    RestorePurchaseButton(busy: $restoring) { dismiss() }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .background(Palette.night)
            }
            .foregroundStyle(Palette.text)
        }
        .onChange(of: model.isPremium) { _, unlocked in
            // After a restore the paywall closes once the learner has read that it worked.
            if unlocked && !restoring { dismiss() }
        }
        .task {
            if store.storefront == nil { await store.loadStorefront() }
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

    /// Where the App Store cannot take a new payment, say so in that storefront's language. The price and the button
    /// stay: an Apple Account balance can still pay. No link and no other way to pay is offered.
    private func storefrontNote(_ note: StorefrontNote) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.amber)
                .padding(.top, 1)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: note.lead)
                    .font(Typo.label(13, weight: .bold))
                    .foregroundStyle(Palette.text)
                Text(verbatim: note.body)
                    .font(Typo.label(13))
                    .foregroundStyle(Palette.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.cellar))
        .accessibilityElement(children: .combine)
        .environment(\.locale, Locale(identifier: note.language))
        .onAppear { Telemetry.record(.storefrontNote(note.key)) }
    }

    /// The course as a churchkhela in two rows of eleven: what is dipped, what is free, what the payment adds.
    private var stringCard: some View {
        let total = Curriculum.lessons.count
        let half = (total + 1) / 2
        let done = model.saved.completedLessons
        return VStack(alignment: .leading, spacing: 12) {
            GeometryReader { proxy in
                let gap: CGFloat = 4
                let width = min(26, (proxy.size.width - CGFloat(half - 1) * gap) / CGFloat(half))
                VStack(alignment: .leading, spacing: 10) {
                    ChurchkhelaString(total: total, ids: 1...half, done: done, showFree: true, bead: CGSize(width: width, height: width * 0.76), spacing: gap)
                    ChurchkhelaString(total: total, ids: (half + 1)...total, done: done, showFree: true, bead: CGSize(width: width, height: width * 0.76), spacing: gap)
                }
            }
            .frame(height: 50)
            WalnutLegend(showFree: done < Access.freeLessons)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Palette.cellar))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Your churchkhela: \(done) of \(total) lessons dipped"))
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
