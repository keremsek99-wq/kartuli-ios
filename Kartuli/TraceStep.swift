import SwiftUI
import UIKit
import CoreText
import KartuliKit

/// Turns one letter into an outline placed inside a drawing area.
enum GlyphOutline {
    static func path(for glyph: String, in rect: CGRect) -> Path? {
        let font = CTFontCreateWithFontDescriptor(Typo.descriptor(Typo.georgianName, weight: 700) as CTFontDescriptor, 200, nil)
        var characters = Array(glyph.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        guard CTFontGetGlyphsForCharacters(font, &characters, &glyphs, characters.count),
              let first = glyphs.first,
              let outline = CTFontCreatePathForGlyph(font, first, nil) else {
            return nil
        }
        let box = outline.boundingBoxOfPath
        guard box.width > 0, box.height > 0, rect.width > 0, rect.height > 0 else { return nil }
        let scale = min(rect.width / box.width, rect.height / box.height)
        // Font outlines have y pointing up; the screen has y pointing down.
        var transform = CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .scaledBy(x: scale, y: -scale)
            .translatedBy(x: -box.midX, y: -box.midY)
        guard let placed = outline.copy(using: &transform) else { return nil }
        return Path(placed)
    }

    /// Points on a grid that fall inside the outline; the trace is judged against these.
    static func samples(of path: Path, step: CGFloat) -> [TracePoint] {
        let box = path.boundingRect
        var points: [TracePoint] = []
        var y = box.minY
        while y <= box.maxY {
            var x = box.minX
            while x <= box.maxX {
                let point = CGPoint(x: x, y: y)
                if path.contains(point) {
                    points.append(TracePoint(x: Double(x), y: Double(y)))
                }
                x += step
            }
            y += step
        }
        return points
    }
}

struct TraceStep: View {
    let letter: Letter
    let onNext: () -> Void

    @State private var strokes: [[CGPoint]] = []
    @State private var current: [CGPoint] = []
    @State private var passed = false
    @State private var misses = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(passed ? "That’s it" : "Trace the letter")
                    .font(Typo.display(30))
                Spacer()
                Chip(verbatim: letter.latin, ink: Palette.night, fill: Palette.amber)
            }
            GeometryReader { proxy in
                let area = CGRect(origin: .zero, size: proxy.size).insetBy(dx: 54, dy: 54)
                let outline = GlyphOutline.path(for: letter.glyph, in: area)
                ZStack {
                    RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Palette.cellar)
                    if let outline {
                        outline.fill(passed ? Palette.vine : Palette.edge)
                    } else {
                        Text(letter.glyph)
                            .font(Typo.georgian(220))
                            .foregroundStyle(passed ? Palette.vine : Palette.edge)
                    }
                    Path { path in
                        for stroke in strokes + [current] {
                            guard let first = stroke.first else { continue }
                            path.move(to: first)
                            for point in stroke.dropFirst() { path.addLine(to: point) }
                        }
                    }
                    .stroke(Palette.amber, style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round))
                    .opacity(passed ? 0 : 1)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard !passed else { return }
                            current.append(value.location)
                        }
                        .onEnded { _ in
                            guard !passed else { return }
                            strokes.append(current)
                            current = []
                            judge(outline: outline)
                        }
                )
            }
            .accessibilityLabel("Drawing area for the letter \(letter.latin)")

            HStack(spacing: 12) {
                Button {
                    strokes = []
                    current = []
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.muted)
                }
                .buttonStyle(Press3D(fill: Palette.raised, edge: Palette.deep))
                .frame(width: 60, height: 66)
                .accessibilityLabel("Clear the drawing")
                PrimaryButton(
                    title: passed ? "Next" : (misses >= 2 ? "Skip for now" : "Trace to continue"),
                    enabled: passed || misses >= 2,
                    fill: passed ? Palette.vine : Palette.amber,
                    edge: passed ? Palette.vineEdge : Palette.amberEdge,
                    action: onNext
                )
            }
        }
    }

    private func judge(outline: Path?) {
        let stroke = strokes.flatMap { $0 }.map { TracePoint(x: Double($0.x), y: Double($0.y)) }
        guard let outline else {
            // No outline to compare with: accept any deliberate stroke.
            if stroke.count > 25 { succeed() }
            return
        }
        let target = GlyphOutline.samples(of: outline, step: 9)
        let coverage = TraceMath.coverage(target: target, stroke: stroke, radius: 20)
        let stray = TraceMath.stray(target: target, stroke: stroke, radius: 26)
        if coverage >= 0.7 && stray <= 0.35 {
            succeed()
        } else if coverage >= 0.35 || stray > 0.6 {
            // A real attempt that missed: count it, so nobody gets stuck on this screen.
            misses += 1
            Haptic.bad()
            if stray > 0.6 { strokes = [] }
        }
        // Several strokes without a pass also unlock the skip.
        if !passed && strokes.count >= 4 { misses = max(misses, 2) }
    }

    private func succeed() {
        passed = true
        Haptic.good()
    }
}
