import SwiftUI

/// Kvi: the qvevri with a face. It rests, wakes and is glad; it never scolds.
/// The jar keeps the colours of its state (resting violet, ready amber, served vine), so it can stand in for `Qvevri`.
struct Kvi: View {
    enum Mood { case calm, sleep, wake, happy, think, table }

    var mood: Mood = .calm
    /// 0...1, how full the jar is drawn, as in `Qvevri`.
    var level: Double = 0.64
    var clay: Color = Palette.amberEdge
    var liquid: Color = Palette.amber
    var lid: Color? = Palette.text
    /// Gentle idle motion; off for jars that should stay still, and always off with Reduce Motion.
    var animated: Bool = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = false

    private var moving: Bool { animated && !reduceMotion }

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let unit = side / 120
            ZStack {
                if mood == .wake || mood == .happy {
                    Circle()
                        .fill(liquid.opacity(mood == .wake ? (phase ? 0.24 : 0.14) : 0.1))
                        .frame(width: side * 0.94, height: side * 0.94)
                        .position(x: side / 2, y: 64 * unit)
                }
                ZStack {
                    Qvevri(level: level, clay: clay, liquid: liquid, lid: nil)
                    if let lid {
                        Capsule()
                            .fill(lid)
                            .frame(width: 40.8 * unit, height: 6.6 * unit)
                            .rotationEffect(.degrees(lidTilt))
                            .position(x: 60 * unit, y: (11.4 + lidLift) * unit)
                    }
                    Canvas { context, size in
                        context.scaleBy(x: size.width / 120, y: size.height / 120)
                        drawFace(in: &context)
                    }
                }
                .frame(width: side, height: side)
                .scaleEffect(x: 1, y: mood == .sleep && phase ? 1.02 : 1, anchor: .bottom)
                .rotationEffect(.degrees(mood == .think ? (phase ? 3 : -3) : 0), anchor: .bottom)
                .offset(y: bob * unit)
                Canvas { context, size in
                    context.scaleBy(x: size.width / 120, y: size.height / 120)
                    drawSurroundings(in: &context)
                }
                .frame(width: side, height: side)
                .opacity(mood == .sleep ? (phase ? 1 : 0.55) : 1)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        .onAppear {
            guard moving else { return }
            withAnimation(.easeInOut(duration: period).repeatForever(autoreverses: true)) { phase = true }
        }
    }

    // MARK: - Motion

    private var period: Double {
        switch mood {
        case .happy: return 0.7
        case .sleep: return 2.8
        case .think: return 1.8
        default: return 2.2
        }
    }

    private var bob: CGFloat {
        guard phase else { return 0 }
        switch mood {
        case .happy: return -5
        case .wake: return -2.5
        case .calm, .table: return -1.5
        case .sleep, .think: return 0
        }
    }

    private var lidLift: CGFloat {
        switch mood {
        case .wake: return phase ? -11 : -8
        case .happy: return -3
        default: return 0
        }
    }

    private var lidTilt: Double {
        switch mood {
        case .wake: return -14
        case .happy: return 8
        default: return 0
        }
    }

    // MARK: - Drawing, in a 120 x 120 space

    private func drawFace(in context: inout GraphicsContext) {
        let ink = Palette.night
        let stroke = StrokeStyle(lineWidth: 2.6, lineCap: .round)
        switch mood {
        case .sleep:
            context.stroke(arc(44, 70, 54, 70, controlY: 74), with: .color(ink), style: stroke)
            context.stroke(arc(66, 70, 76, 70, controlY: 74), with: .color(ink), style: stroke)
        case .happy, .table:
            let joy = StrokeStyle(lineWidth: 2.8, lineCap: .round)
            context.stroke(arc(44, 71, 54, 71, controlY: 64), with: .color(ink), style: joy)
            context.stroke(arc(66, 71, 76, 71, controlY: 64), with: .color(ink), style: joy)
        case .calm, .wake, .think:
            for x in [49.0, 71.0] {
                context.fill(Path(ellipseIn: CGRect(x: x - 4.2, y: 69 - 5.2, width: 8.4, height: 10.4)), with: .color(ink))
                let shift: CGPoint = mood == .think ? CGPoint(x: -1.6, y: -1.4) : .zero
                // The highlight sits up and to the right; when thinking, the eyes look up and to the left.
                context.fill(Path(ellipseIn: CGRect(x: x + shift.x, y: 65.8 + shift.y, width: 2.8, height: 2.8)), with: .color(Palette.text))
            }
        }
        let blush = mood == .happy || mood == .table ? 0.75 : (mood == .sleep ? 0.3 : 0.55)
        for x in [40.0, 80.0] {
            context.fill(Path(ellipseIn: CGRect(x: x - 5, y: 76, width: 10, height: 6)), with: .color(Palette.pomegranate.opacity(blush)))
        }
        switch mood {
        case .calm, .wake, .table:
            context.stroke(arc(54, 80, 66, 80, controlY: 86), with: .color(ink), style: stroke)
        case .happy:
            var laugh = Path()
            laugh.move(to: CGPoint(x: 52, y: 79))
            laugh.addQuadCurve(to: CGPoint(x: 68, y: 79), control: CGPoint(x: 60, y: 92))
            laugh.closeSubpath()
            context.fill(laugh, with: .color(ink))
        case .think, .sleep:
            context.stroke(Path(ellipseIn: CGRect(x: 57.6, y: 79.6, width: 4.8, height: 4.8)), with: .color(ink), style: StrokeStyle(lineWidth: 2.2))
        }
    }

    private func drawSurroundings(in context: inout GraphicsContext) {
        switch mood {
        case .sleep:
            var ground = Path()
            ground.move(to: CGPoint(x: 0, y: 96))
            ground.addQuadCurve(to: CGPoint(x: 120, y: 96), control: CGPoint(x: 60, y: 84))
            ground.addLine(to: CGPoint(x: 120, y: 120))
            ground.addLine(to: CGPoint(x: 0, y: 120))
            ground.closeSubpath()
            context.fill(ground, with: .color(Palette.raised))
            context.draw(Text(verbatim: "z").font(.system(size: 11, weight: .bold)).foregroundColor(Palette.muted), at: CGPoint(x: 89, y: 27))
            context.draw(Text(verbatim: "z").font(.system(size: 8, weight: .bold)).foregroundColor(Palette.muted), at: CGPoint(x: 97, y: 17))
        case .wake:
            let spark = StrokeStyle(lineWidth: 2.4, lineCap: .round)
            // Inside the frame: a Canvas does not draw past its edges.
            for (from, to) in [(CGPoint(x: 30, y: 18), CGPoint(x: 23, y: 11)), (CGPoint(x: 90, y: 18), CGPoint(x: 97, y: 11)), (CGPoint(x: 22, y: 34), CGPoint(x: 14, y: 32)), (CGPoint(x: 98, y: 34), CGPoint(x: 106, y: 32))] {
                var line = Path()
                line.move(to: from)
                line.addLine(to: to)
                context.stroke(line, with: .color(Palette.amberLight), style: spark)
            }
        case .think:
            context.draw(Text(verbatim: "?").font(.system(size: 20, weight: .bold)).foregroundColor(Palette.violet), at: CGPoint(x: 95, y: 26))
        case .happy:
            let dots: [(CGFloat, CGFloat, CGFloat, Color)] = [(20, 30, 2.4, Palette.vine), (102, 36, 2.4, Palette.violet), (14, 62, 2, Palette.sky), (106, 66, 2, Palette.pomegranate), (98, 14, 2, Palette.amberLight)]
            for (x, y, r, color) in dots {
                context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(color))
            }
        case .table:
            context.fill(Path(roundedRect: CGRect(x: 6, y: 100, width: 108, height: 6), cornerRadius: 3), with: .color(Palette.edge))
            for (index, glyph) in ["ა", "ბ", "გ"].enumerated() {
                let x = 26 + CGFloat(index) * 25
                context.fill(Path(roundedRect: CGRect(x: x, y: 84, width: 18, height: 16), cornerRadius: 4), with: .color(Palette.text))
                context.draw(Text(verbatim: glyph).font(Typo.georgian(12)).foregroundColor(Palette.night), at: CGPoint(x: x + 9, y: 92))
            }
        case .calm:
            break
        }
    }

    private func arc(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, controlY: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: x1, y: y1))
        path.addQuadCurve(to: CGPoint(x: x2, y: y2), control: CGPoint(x: (x1 + x2) / 2, y: controlY))
        return path
    }
}

#Preview {
    HStack {
        Kvi(mood: .sleep, clay: Palette.edge, liquid: Palette.violetEdge, lid: Palette.violet)
        Kvi(mood: .wake)
        Kvi(mood: .happy)
        Kvi(mood: .think)
        Kvi(mood: .table, level: 0.25, clay: Palette.vineEdge, liquid: Palette.vine, lid: nil)
    }
    .padding()
    .background(Palette.night)
}
