import SwiftUI
import KartuliKit

struct WelcomeView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Screen {
            VStack(alignment: .leading, spacing: 10) {
                Spacer()
                ZStack {
                    Circle()
                        .stroke(Palette.amber.opacity(0.25), lineWidth: 8)
                        .frame(width: 210, height: 210)
                    Circle()
                        .fill(Palette.amber)
                        .frame(width: 150, height: 150)
                    Text("ქ")
                        .font(Typo.georgian(96))
                        .foregroundStyle(Palette.night)
                }
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
                Spacer()
                Text("ქართული")
                    .font(Typo.georgian(54))
                    .foregroundStyle(Palette.amber)
                Text("Read your first Georgian word in a minute.")
                    .font(Typo.display(22))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer().frame(height: 24)
                // "Why Georgian?" used to sit here. Its answer was stored and never used, so it was one more
                // screen between the learner and the first letter.
                PrimaryButton(title: "Start") { model.route = .name }
            }
        }
    }
}

struct WhyView: View {
    @EnvironmentObject private var model: AppModel
    @State private var picked = "Family"

    private struct Reason: Identifiable {
        let title: String
        let glyph: String
        let ink: Color
        var id: String { title }
    }

    private let reasons: [Reason] = [
        Reason(title: "Family", glyph: "დ", ink: Palette.amber),
        Reason(title: "Travel", glyph: "გ", ink: Palette.sky),
        Reason(title: "Roots", glyph: "ვ", ink: Palette.vine),
        Reason(title: "The script", glyph: "ჯ", ink: Palette.pomegranate)
    ]

    var body: some View {
        Screen {
            VStack(alignment: .leading, spacing: 22) {
                CloseBar(total: 2, done: 1) { model.route = .welcome }
                Text("Why Georgian?")
                    .font(Typo.display(32))
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 20) {
                    ForEach(reasons) { reason in
                        let selected = picked == reason.title
                        Button {
                            Haptic.tap()
                            picked = reason.title
                        } label: {
                            VStack(spacing: 10) {
                                Text(reason.glyph)
                                    .font(Typo.georgian(84))
                                    .foregroundStyle(reason.ink)
                                    .accessibilityHidden(true)
                                Text(loc: reason.title)
                                    .font(Typo.display(18))
                                    .foregroundStyle(Palette.text)
                            }
                        }
                        .buttonStyle(
                            Press3D(
                                fill: selected ? Palette.raised : Palette.cellar,
                                edge: selected ? Palette.amberEdge : Palette.deep,
                                radius: 28,
                                depth: 8
                            )
                        )
                        .frame(height: 200)
                        .overlay {
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .strokeBorder(selected ? Palette.amber : Color.clear, lineWidth: 3)
                                .padding(.bottom, 8)
                                .allowsHitTesting(false)
                        }
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                Spacer(minLength: 0)
                PrimaryButton(title: "Next") {
                    model.saved.reason = picked
                    model.route = .name
                }
            }
        }
    }
}

struct NameView: View {
    @EnvironmentObject private var model: AppModel
    @State private var name = ""
    @FocusState private var focused: Bool

    private var glyphs: [String] { NameTransliterator.glyphs(for: name, language: Locale.current.language.languageCode?.identifier) }

    var body: some View {
        Screen {
            VStack(alignment: .leading, spacing: 20) {
                CloseBar(total: 1, done: 1) { model.route = .welcome }
                Text("What’s your name?")
                    .font(Typo.display(32))
                TextField("", text: $name, prompt: Text("First name").foregroundColor(Palette.locked))
                    .font(Typo.display(26))
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .textContentType(.givenName)
                    .submitLabel(.done)
                    .focused($focused)
                    .padding(.horizontal, 20)
                    .frame(height: 68)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.cellar))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Palette.amber, lineWidth: 2.5))
                    .onChange(of: name) { _, value in
                        if value.count > 12 { name = String(value.prefix(12)) }
                    }

                VStack(spacing: 18) {
                    Text("IN GEORGIAN")
                        .font(Typo.label(12))
                        .tracking(1)
                        .foregroundStyle(Palette.muted)
                    if glyphs.isEmpty {
                        Text("…")
                            .font(Typo.georgian(40))
                            .foregroundStyle(Palette.locked)
                    } else {
                        NameTiles(glyphs: glyphs, owned: [])
                    }
                    Text(glyphs.isEmpty ? "Type your name to see it." : "You can’t read it yet.\nGive it 3 minutes.")
                        .font(Typo.display(18))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(glyphs.isEmpty ? Palette.muted : Palette.amber)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Palette.cellar))

                PrimaryButton(title: "Start lesson 1") {
                    focused = false
                    model.saved.name = name.trimmingCharacters(in: .whitespaces)
                    model.route = .lesson(1)
                }
            }
        }
        .onAppear { name = model.saved.name }
    }
}

/// The learner's name in Georgian letters: owned letters lit, the rest dim.
struct NameTiles: View {
    let glyphs: [String]
    let owned: [String]
    var litFill: Color = Palette.night
    var litInk: Color = Palette.amber
    var dimFill: Color = Palette.raised
    var dimInk: Color = Palette.locked

    var body: some View {
        let shown = Array(glyphs.prefix(12))
        let width: CGFloat = shown.count > 7 ? 30 : 42
        HStack(spacing: 6) {
            ForEach(Array(shown.enumerated()), id: \.offset) { _, glyph in
                let lit = owned.contains(glyph)
                Text(glyph)
                    .font(Typo.georgian(width * 0.68))
                    .foregroundStyle(lit ? litInk : dimInk)
                    .frame(width: width, height: width * 1.32)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(lit ? litFill : dimFill))
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Your name in Georgian letters")
    }
}
