import SwiftUI
import KartuliKit

/// Çurçhela (churchkhela): walnuts on a string, dipped in grape juice. One walnut per lesson; a finished lesson is dipped.
extension Palette {
    static let dipped = Color(hex: 0x8E2741)
    static let dippedEdge = Color(hex: 0x5E1428)
    static let walnut = Color(hex: 0xC9A27A)
    static let walnutEdge = Color(hex: 0x8A6A48)
    static let thread = Color(hex: 0x8C7A98)
    static let rose = Color(hex: 0xE58AA3)
}

/// A walnut's outline crease, drawn across the nut like the groove on a real one.
private struct WalnutGroove: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width, h = rect.height
        path.move(to: CGPoint(x: rect.minX + w * 0.2, y: rect.minY + h * 0.41))
        path.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.5, y: rect.minY + h * 0.41), control: CGPoint(x: rect.minX + w * 0.33, y: rect.minY + h * 0.27))
        path.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.8, y: rect.minY + h * 0.41), control: CGPoint(x: rect.minX + w * 0.67, y: rect.minY + h * 0.55))
        return path
    }
}

struct Walnut: View {
    enum Kind { case dipped, free, raw }
    var kind: Kind
    /// The next lesson: an amber ring around a walnut that is not dipped yet.
    var next = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                Ellipse().fill(fill)
                if next {
                    Ellipse().strokeBorder(Palette.amber, lineWidth: max(2, size.width * 0.08))
                }
                WalnutGroove()
                    .stroke(groove, style: StrokeStyle(lineWidth: max(1.2, size.width * 0.055), lineCap: .round))
                if kind == .dipped {
                    Ellipse()
                        .fill(Color.white.opacity(0.28))
                        .frame(width: size.width * 0.24, height: size.height * 0.18)
                        .position(x: size.width * 0.33, y: size.height * 0.32)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var fill: Color {
        switch kind {
        case .dipped: return Palette.dipped
        case .free: return Palette.amber
        case .raw: return Palette.walnut
        }
    }

    private var groove: Color {
        switch kind {
        case .dipped: return Palette.dippedEdge
        case .free: return Palette.amberEdge
        case .raw: return Palette.walnutEdge
        }
    }
}

/// The whole course as one string: dipped walnuts for finished lessons, a ring on the next one.
/// Vertical on Home (hanging from a hook, as churchkhela hangs at the market), horizontal in the plan and the paywall.
struct ChurchkhelaString: View {
    enum Axis { case vertical, horizontal }
    var axis: Axis = .horizontal
    var total = Curriculum.lessons.count
    /// Which walnuts this piece of string shows; the paywall hangs the course in two rows.
    var ids: ClosedRange<Int>? = nil
    var done: Int
    /// Lessons that cost nothing are drawn amber until they are dipped.
    var showFree = false
    var bead = CGSize(width: 30, height: 22)
    var spacing: CGFloat = 2
    var onTap: ((Int) -> Void)?

    var body: some View {
        Group {
            if axis == .vertical {
                VStack(spacing: spacing) { beads }
                    .background(alignment: .center) {
                        Rectangle().fill(Palette.thread).frame(width: 2)
                    }
            } else {
                HStack(spacing: spacing) { beads }
                    .background(alignment: .center) {
                        Rectangle().fill(Palette.thread).frame(height: 2)
                    }
            }
        }
        .accessibilityElement(children: onTap == nil ? .ignore : .contain)
        .accessibilityLabel(Text("Your churchkhela: \(done) of \(total) lessons dipped"))
    }

    @ViewBuilder private var beads: some View {
        ForEach(ids ?? 1...max(total, 1), id: \.self) { id in
            let kind: Walnut.Kind = id <= done ? .dipped : (showFree && Access.isFree(lessonID: id) ? .free : .raw)
            let walnut = Walnut(kind: kind, next: id == done + 1).frame(width: bead.width, height: bead.height)
            if let onTap {
                Button {
                    onTap(id)
                } label: {
                    walnut
                        // A walnut is small to look at; the tap area is not.
                        .frame(minWidth: axis == .vertical ? 44 : bead.width, minHeight: axis == .vertical ? bead.height : 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(id <= done ? Text("Play lesson \(id) again") : (id == done + 1 ? Text("Start lesson \(id)") : Text("Lesson \(id), locked")))
            } else {
                walnut
            }
        }
    }
}

/// Legend under a string: which colour means what.
struct WalnutLegend: View {
    var showFree = true

    var body: some View {
        HStack(spacing: 14) {
            item(Palette.dipped, Text("dipped"))
            if showFree { item(Palette.amber, Text("free")) }
            item(Palette.walnut, Text("with Kartuli Full"))
        }
        .font(Typo.label(12, weight: .medium))
        .foregroundStyle(Palette.muted)
    }

    private func item(_ color: Color, _ label: Text) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 9, height: 9)
            label
        }
    }
}

/// One short note on the dessert the screens are built around, so the metaphor explains itself.
struct ChurchkhelaNote: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 2) {
                Walnut(kind: .dipped).frame(width: 16, height: 12)
                Walnut(kind: .dipped).frame(width: 16, height: 12)
                Walnut(kind: .raw).frame(width: 16, height: 12)
            }
            .background(Rectangle().fill(Palette.thread).frame(width: 1.5))
            .padding(.top, 3)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "ჩურჩხელა · churchkhela")
                    .font(Typo.georgian(15))
                    .foregroundStyle(Palette.rose)
                Text("Walnuts on a string, dipped in grape juice and dried in the sun. Every lesson you finish dips one more.")
                    .font(Typo.label(13, weight: .medium))
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 14)
        .overlay(alignment: .top) { Rectangle().fill(Palette.line).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }
}
