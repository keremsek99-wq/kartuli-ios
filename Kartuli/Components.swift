import SwiftUI

/// The pressable look: a face that sinks onto a darker edge.
struct Press3D: ButtonStyle {
    var fill: Color = Palette.amber
    var edge: Color = Palette.amberEdge
    var radius: CGFloat = 20
    var depth: CGFloat = 6

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .offset(y: configuration.isPressed ? depth : 0)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(edge).offset(y: depth))
            .padding(.bottom, depth)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

struct PrimaryButton: View {
    let title: LocalizedStringKey
    var enabled: Bool = true
    var fill: Color = Palette.amber
    var edge: Color = Palette.amberEdge
    let action: () -> Void

    var body: some View {
        Button {
            Haptic.tap()
            action()
        } label: {
            Text(title)
                .font(Typo.display(19))
                .foregroundStyle(Palette.night)
        }
        .buttonStyle(Press3D(fill: fill, edge: edge))
        .frame(height: 66)
        .opacity(enabled ? 1 : 0.35)
        .disabled(!enabled)
    }
}

struct SegmentedBar: View {
    let total: Int
    let done: Int

    var body: some View {
        Group {
            if total > 10 {
                // A lesson can have twenty steps or more; as separate pills they shrink to dots.
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Palette.raised)
                        Capsule()
                            .fill(Palette.amber)
                            .frame(width: max(12, proxy.size.width * CGFloat(min(done, total)) / CGFloat(max(total, 1))))
                    }
                }
                .frame(height: 12)
                .animation(.easeOut(duration: 0.25), value: done)
            } else {
                HStack(spacing: 5) {
                    ForEach(0..<max(total, 1), id: \.self) { index in
                        Capsule()
                            .fill(index < done ? Palette.amber : Palette.raised)
                            .frame(height: 12)
                    }
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Step \(min(done, total)) of \(total)")
    }
}

struct CloseBar: View {
    let total: Int
    let done: Int
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Palette.muted)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Close")
            SegmentedBar(total: total, done: done)
        }
    }
}

struct LetterTile: View {
    let glyph: String
    var size: CGFloat = 64
    var fill: Color = Palette.amber
    var edge: Color = Palette.amberEdge
    var ink: Color = Palette.night

    var body: some View {
        Text(glyph)
            .font(Typo.georgian(size * 0.56))
            .foregroundStyle(ink)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).fill(fill))
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).fill(edge).offset(y: 6))
            .padding(.bottom, 6)
    }
}

/// The clay wine jar, drawn from the same outline as the design.
struct QvevriShape: Shape {
    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / 120
        let dx = rect.midX - 60 * scale
        let dy = rect.midY - 61 * scale
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: dx + x * scale, y: dy + y * scale) }
        var path = Path()
        path.move(to: point(46, 14))
        path.addLine(to: point(74, 14))
        path.addCurve(to: point(98, 66), control1: point(74, 26), control2: point(98, 38))
        path.addCurve(to: point(60, 108), control1: point(98, 94), control2: point(78, 108))
        path.addCurve(to: point(22, 66), control1: point(42, 108), control2: point(22, 94))
        path.addCurve(to: point(46, 14), control1: point(22, 38), control2: point(46, 26))
        path.closeSubpath()
        return path
    }
}

struct Qvevri: View {
    /// 0...1, how full the jar is drawn.
    var level: Double
    var clay: Color = Palette.amberEdge
    var liquid: Color = Palette.amber
    var lid: Color? = Palette.text

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let clamped = min(max(level, 0), 1)
            ZStack {
                QvevriShape().fill(clay)
                QvevriShape()
                    .fill(liquid)
                    .mask(alignment: .bottom) {
                        Rectangle().frame(height: side * CGFloat(0.12 + 0.72 * clamped))
                    }
                if let lid {
                    Capsule()
                        .fill(lid)
                        .frame(width: side * 0.34, height: side * 0.055)
                        .position(x: proxy.size.width / 2, y: proxy.size.height / 2 - side * 0.405)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct Chip: View {
    let text: Text
    var ink: Color = Palette.amber
    var fill: Color = Palette.cellar

    init(text: LocalizedStringKey, ink: Color = Palette.amber, fill: Color = Palette.cellar) {
        self.text = Text(text)
        self.ink = ink
        self.fill = fill
    }

    /// For text that is not English to translate, such as a romanization.
    init(verbatim: String, ink: Color = Palette.amber, fill: Color = Palette.cellar) {
        self.text = Text(verbatim: verbatim)
        self.ink = ink
        self.fill = fill
    }

    var body: some View {
        text
            .font(Typo.display(15))
            .foregroundStyle(ink)
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(Capsule().fill(fill))
    }
}

struct Screen<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            content()
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 18)
        }
        .foregroundStyle(Palette.text)
    }
}

/// Looks up English text that comes from data (a word's meaning, a lesson title) in Localizable.strings.
/// Text written as a literal in a view is translated by SwiftUI itself and does not need this.
func loc(_ english: String) -> String {
    Bundle.main.localizedString(forKey: english, value: english, table: nil)
}

extension Text {
    /// A Text for English that comes from data rather than a literal, translated when a translation exists.
    init(loc english: String) {
        self.init(verbatim: loc(english))
    }
}
