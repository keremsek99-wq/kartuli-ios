import SwiftUI
import KartuliKit

/// Who the learner is at the table, what they have gathered, and the few settings there are.
struct ProfileView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var confirmErase = false
    @State private var titleTaps = 0
    @State private var showPaywall = false
    @State private var restoring = false

    var body: some View {
        let served = Cellar.servedWords(model.saved.jars)
        let seat = Seat.current(served: served)
        let inCellar = model.saved.jars.filter { !$0.served }.count
        ZStack {
            Palette.night.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text("Profile")
                            .font(Typo.display(28))
                            // In debug and TestFlight builds, seven taps on the title reveal the tester options. App Store installs never show them.
                            .onTapGesture { titleTaps += 1 }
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

                    VStack(spacing: 14) {
                        if !model.nameGlyphs.isEmpty {
                            // Owned letters are the bright ones, as everywhere else in the app.
                            // A letter with a sharp or breathy twin can be switched by tapping it.
                            let glyphs = Array(model.nameGlyphs.prefix(12))
                            let width: CGFloat = glyphs.count > 7 ? 30 : 42
                            HStack(spacing: 6) {
                                ForEach(Array(glyphs.enumerated()), id: \.offset) { index, glyph in
                                    let lit = model.ownedLetters.contains(glyph)
                                    let canSwitch = NameTransliterator.hasAlternative(glyph)
                                    Button {
                                        Haptic.tap()
                                        model.switchNameLetter(at: index)
                                    } label: {
                                        Text(glyph)
                                            .font(Typo.georgian(width * 0.68))
                                            .foregroundStyle(lit ? Palette.night : Palette.locked)
                                            .frame(width: width, height: width * 1.32)
                                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(lit ? Palette.amber : Palette.raised))
                                            .overlay(alignment: .bottom) {
                                                if canSwitch {
                                                    Capsule().fill(Palette.violet).frame(width: width * 0.4, height: 3).offset(y: 7)
                                                }
                                            }
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(!canSwitch)
                                    .accessibilityLabel(canSwitch ? "Letter \(index + 1), tap to switch its form" : "Letter \(index + 1)")
                                }
                            }
                            .padding(.bottom, 6)
                            Text(model.saved.name)
                                .font(Typo.display(20))
                            if model.nameGlyphs.contains(where: { NameTransliterator.hasAlternative($0) }) {
                                Text("Spelled wrong? Tap an underlined letter to switch it.")
                                    .font(Typo.label(12))
                                    .foregroundStyle(Palette.muted)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        VStack(spacing: 2) {
                            Text(seat.georgian)
                                .font(Typo.georgian(30))
                                .foregroundStyle(Palette.amber)
                            Text("Your seat: \(loc(seat.english))")
                                .font(Typo.label(14))
                                .foregroundStyle(Palette.muted)
                        }
                        if let next = Seat.next(served: served) {
                            Text("\(next.remaining) more on the table to sit as \(loc(next.seat.english))")
                                .font(Typo.label(13))
                                .foregroundStyle(Palette.muted)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 22)
                    .padding(.horizontal, 14)
                    .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Palette.cellar))

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                        stat("\(model.ownedLetters.count)/33", "letters", Palette.amber)
                        stat("\(served)", "words learned", Palette.vine)
                        // Some of these may be ready rather than resting, so the label only says where they are.
                        stat("\(inCellar)", "lessons in review", Palette.violet)
                        stat("\((model.saved.playedDays ?? []).count)", "days played", Palette.sky)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("REMINDERS")
                            .font(Typo.label(12))
                            .tracking(1)
                            .foregroundStyle(Palette.muted)
                        HStack(spacing: 12) {
                            Image(systemName: model.remindersAllowed == false ? "bell.slash.fill" : "bell.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(model.remindersAllowed == false ? Palette.locked : Palette.amber)
                            Text(reminderText)
                                .font(Typo.display(15))
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            if model.remindersAllowed == nil {
                                Button {
                                    Task { await model.turnOnReminders() }
                                } label: {
                                    Text("Turn on")
                                        .font(Typo.display(14))
                                        .foregroundStyle(Palette.night)
                                        .padding(.horizontal, 14)
                                        .frame(height: 44)
                                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.amber))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))

                    HStack(spacing: 12) {
                        Image(systemName: model.isPremium ? "checkmark.seal.fill" : "lock.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(model.isPremium ? Palette.vine : Palette.amber)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(model.isPremium ? "Everything is unlocked" : "Free: the first \(Access.freeLessons) lessons")
                                .font(Typo.display(15))
                            if !model.isPremium {
                                Text("One payment opens the rest.")
                                    .font(Typo.label(13))
                                    .foregroundStyle(Palette.muted)
                            }
                        }
                        Spacer(minLength: 0)
                        if !model.isPremium {
                            Button {
                                showPaywall = true
                            } label: {
                                Text("See")
                                    .font(Typo.display(14))
                                    .foregroundStyle(Palette.night)
                                    .padding(.horizontal, 16)
                                    .frame(height: 44)
                                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.amber))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))

                    // Bought on another device, or reinstalled: the way back should not need the paywall.
                    // Stays on screen until its answer has been read, even once the purchase is back.
                    if !model.isPremium || restoring {
                        RestorePurchaseButton(busy: $restoring)
                    }

                    if Build.isTester && (titleTaps >= 7 || model.saved.fastRest) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("TESTING")
                            .font(Typo.label(12))
                            .tracking(1)
                            .foregroundStyle(Palette.muted)
                        Toggle(isOn: $model.saved.fastRest) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Fast rest")
                                    .font(Typo.display(16))
                                Text("A qvevri rests one minute per day instead of a real day.")
                                    .font(Typo.label(13))
                                    .foregroundStyle(Palette.muted)
                            }
                        }
                        .tint(Palette.vine)
                        Toggle(isOn: Binding(get: { model.saved.testerPremium == true }, set: { model.saved.testerPremium = $0 })) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Unlocked (testing)")
                                    .font(Typo.display(16))
                                Text("Behaves as if the purchase were owned. Turn off to see the paywall.")
                                    .font(Typo.label(13))
                                    .foregroundStyle(Palette.muted)
                            }
                        }
                        .tint(Palette.vine)
                        if model.nextLesson != nil {
                            Button {
                                Haptic.tap()
                                model.finishAllLessons()
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Open every lesson")
                                        .font(Typo.display(16))
                                        .foregroundStyle(Palette.sky)
                                    Text("Marks the remaining lessons as done and seals their qvevri, so later screens can be tested.")
                                        .font(Typo.label(13))
                                        .foregroundStyle(Palette.muted)
                                        .multilineTextAlignment(.leading)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                        }
                        Text(Speaker.shared.sourceDescription)
                            .font(Typo.label(13))
                            .foregroundStyle(Palette.muted)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))
                    }

                    // A link the learner opens on purpose. Not the system prompt, and not a star picker.
                    if let writeReview = URL(string: "https://apps.apple.com/app/id6841826845?action=write-review") {
                        Button {
                            Haptic.tap()
                            openURL(writeReview)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(Palette.amber)
                                    .accessibilityHidden(true)
                                Text("Rate Kartuli")
                                    .font(Typo.display(15))
                                Spacer(minLength: 0)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Palette.muted)
                                    .accessibilityHidden(true)
                            }
                            .padding(16)
                            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        confirmErase = true
                    } label: {
                        Text("Erase progress and start over")
                            .font(Typo.display(15))
                            .foregroundStyle(Palette.pomegranate)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                    }
                    .buttonStyle(.plain)
                }
                .padding(24)
            }
            .foregroundStyle(Palette.text)
        }
        .task { await model.refreshReminderState() }
        .sheet(isPresented: $showPaywall) {
            PaywallView(source: FunnelSource.profile)
                .environmentObject(model)
        }
        .confirmationDialog("Erase every letter, word and qvevri?", isPresented: $confirmErase, titleVisibility: .visible) {
            Button("Erase everything", role: .destructive) {
                model.reset()
                dismiss()
            }
            Button("Keep my progress", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }

    private var reminderText: LocalizedStringKey {
        switch model.remindersAllowed {
        case .some(true): return "You get one message when a review is due."
        case .some(false): return "Off. Turn notifications on for Kartuli in the Settings app."
        case .none: return "Get one reminder when a review is due."
        }
    }

    private func stat(_ value: String, _ label: LocalizedStringKey, _ ink: Color) -> some View {
        VStack(spacing: 2) {
            Text(verbatim: value)
                .font(Typo.display(28))
                .foregroundStyle(ink)
            Text(label)
                .font(Typo.label(13))
                .foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))
    }
}
