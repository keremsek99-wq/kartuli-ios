import CoreText
import KartuliKit
import SwiftUI
import UIKit

/// The name card: one drawing, at any moment of its time line. The screen, the still image and every video frame go
/// through `draw`, so what is shared is what was shown. Coordinates are those of the 1080 x 1920 video.
///
/// The word sits above the middle and nothing is drawn in the bottom fifth or at the very top, where TikTok and Reels
/// lay their own buttons and captions over a video.
final class NameCardScene: @unchecked Sendable {
    static let size = CGSize(width: 1080, height: 1920)

    /// Each card keeps its files in a folder of its own.
    let id = UUID()
    let name: String
    let duration: Double

    private struct Point { let x, y, r: CGFloat }
    private struct Cell {
        let outline: CGPath
        let strokes: [[Point]]
        let length: CGFloat
        let origin: CGPoint
        let centre: CGFloat
        let size: CGFloat
        let sound: String
        let letterName: String
    }

    private let cells: [Cell]
    private let slot: Double
    private let writing: Double
    private let nameSize: CGFloat
    private let inGeorgian = loc("IN GEORGIAN")
    private let question = loc("What does your name look like?")
    private let mark = loc("Kvi — learn Georgian")
    private let storeName = "App Store · " + loc("Kvi: Learn Georgian Alphabet")

    private static let start = 0.45
    private static let hold = 2.2
    private static let middle: CGFloat = 880
    private static let widest: CGFloat = 900
    private static let soundSize: CGFloat = 50
    private static let nameLabelSize: CGFloat = 32

    init(name: String, words: [[String]]) {
        self.name = name
        let lines = Self.lines(words)
        let count = max(1, lines.reduce(0) { $0 + $1.count })
        writing = max(2.4, min(3.9, 0.6 * Double(count)))
        slot = writing / Double(count)
        duration = Self.start + writing + Self.hold
        nameSize = Self.fit(name, largest: 128, width: 860)
        cells = Self.layout(lines)
    }

    // MARK: - Layout

    /// One line up to eight letters; longer names, and two names, take two lines.
    private static func lines(_ words: [[String]]) -> [[String]] {
        let letters = words.flatMap { $0 }
        if words.count > 1 && letters.count > 6 {
            // More than two names: the last ones share the second line.
            return [words[0], words.dropFirst().flatMap { $0 }]
        }
        if letters.count <= 8 { return [letters] }
        let half = (letters.count + 1) / 2
        return [Array(letters[..<half]), Array(letters[half...])]
    }

    private static func layout(_ lines: [[String]]) -> [Cell] {
        let font = CTFontCreateWithFontDescriptor(Typo.descriptor(Typo.georgianName, weight: 700) as CTFontDescriptor, 1000, nil)
        var glyphs: [String: (path: CGPath, advance: CGFloat, label: CGFloat)] = [:]
        for letter in Set(lines.flatMap { $0 }) {
            var characters = Array(letter.utf16)
            var ids = [CGGlyph](repeating: 0, count: characters.count)
            guard CTFontGetGlyphsForCharacters(font, &characters, &ids, characters.count),
                  let path = CTFontCreatePathForGlyph(font, ids[0], nil) else { continue }
            var advance = CGSize.zero
            CTFontGetAdvancesForGlyphs(font, .horizontal, &ids, &advance, 1)
            let label = max(
                width(LetterNames.letters[letter]?.latin ?? "", soundSize),
                width(LetterNames.all[letter] ?? "", nameLabelSize)
            ) + 10
            glyphs[letter] = (path, advance.width, label)
        }
        func column(_ letter: String, _ size: CGFloat) -> CGFloat {
            glyphs[letter].map { max($0.advance * size / 1000, $0.label) } ?? 0
        }
        func lineWidth(_ line: [String], _ size: CGFloat) -> CGFloat {
            var total = size * 0.05 * CGFloat(max(0, line.count - 1))
            for letter in line { total += column(letter, size) }
            return total
        }
        var size: CGFloat = lines.count > 1 ? 300 : 430
        while size > 60, (lines.map { lineWidth($0, size) }.max() ?? 0) > widest { size -= 4 }

        let lineHeight = size * 1.05 + 156
        let top = middle - lineHeight * CGFloat(lines.count - 1) / 2 + size * 0.16
        var cells: [Cell] = []
        for (row, line) in lines.enumerated() {
            var x = Self.size.width / 2 - lineWidth(line, size) / 2
            let y = top + CGFloat(row) * lineHeight
            for letter in line {
                guard let glyph = glyphs[letter] else { continue }
                let width = column(letter, size)
                let origin = CGPoint(x: x + (width - glyph.advance * size / 1000) / 2, y: y)
                // Font units have y pointing up; the card has y pointing down.
                var place = CGAffineTransform(translationX: origin.x, y: origin.y).scaledBy(x: size / 1000, y: -size / 1000)
                let strokes = (LetterStrokes.all[letter] ?? []).map { Self.points($0, origin: origin, scale: size / 1000) }
                cells.append(Cell(
                    outline: glyph.path.copy(using: &place) ?? glyph.path,
                    strokes: strokes,
                    length: strokes.reduce(0) { $0 + length(of: $1) },
                    origin: origin,
                    centre: x + width / 2,
                    size: size,
                    sound: LetterNames.letters[letter]?.latin ?? "",
                    letterName: LetterNames.all[letter] ?? ""
                ))
                x += width + size * 0.05
            }
        }
        return cells
    }

    private static func points(_ flat: [Int], origin: CGPoint, scale: CGFloat) -> [Point] {
        var points: [Point] = []
        var at = 0
        while at + 2 < flat.count {
            let x = CGFloat(flat[at]) * scale, y = CGFloat(flat[at + 1]) * scale, r = CGFloat(flat[at + 2]) * scale
            points.append(Point(x: origin.x + x, y: origin.y - y, r: r))
            at += 3
        }
        return points
    }

    private static func length(of stroke: [Point]) -> CGFloat {
        var sum: CGFloat = 0
        for (from, to) in zip(stroke, stroke.dropFirst()) { sum += hypot(to.x - from.x, to.y - from.y) }
        return sum
    }

    // MARK: - Drawing

    /// Draws the card at `time` into a context whose origin is top left and which is scaled to 1080 x 1920.
    func draw(in context: CGContext, at time: Double) {
        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }
        let written = Self.start + writing
        let done = Self.ease((time - written) / 0.45)

        context.setFillColor(Self.colour(0x15101A))
        context.fill(CGRect(origin: .zero, size: Self.size))
        glow(context, CGPoint(x: 540, y: 860), 900, 0x8E2741, 0.5 + 0.18 * done)
        glow(context, CGPoint(x: 900, y: 1750), 700, 0x6B52C9, 0.16)
        glow(context, CGPoint(x: 120, y: 150), 600, 0xF0B23E, 0.1 + 0.06 * done)

        text(name, size: nameSize, x: 540, y: 360, 0xF4EEF0)
        text(inGeorgian, size: Self.fit(inGeorgian, largest: 40, width: 800, tracking: 7), x: 540, y: 434, 0xF0B23E, tracking: 7)

        // The finished word swells once.
        let beat: Double = min(1, max(0, (time - written) / 0.5))
        let pulse = CGFloat(1 + 0.045 * sin(Double.pi * beat))
        context.saveGState()
        context.translateBy(x: 540, y: Self.middle)
        context.scaleBy(x: pulse, y: pulse)
        context.translateBy(x: -540, y: -Self.middle)
        for (index, cell) in cells.enumerated() {
            let progress: Double = (time - Self.start - Double(index) * slot) / (slot * 0.94)
            fill(context, cell.outline, Self.colour(0xF4EEF0, 0.07))
            if progress >= 1 {
                fill(context, cell.outline, Self.colour(0xF0B23E))
            } else if progress > 0 {
                write(context, cell, 0.35 * Self.ease(progress) + 0.65 * CGFloat(progress))
            }
            let shown = Self.ease((progress - 0.55) / 0.45)
            if shown > 0 {
                let y = cell.origin.y + cell.size * 0.3 + 48 + 14 * (1 - shown)
                text(cell.sound, size: Self.soundSize, x: cell.centre, y: y, 0xF4EEF0, shown)
                text(cell.letterName, size: Self.nameLabelSize, x: cell.centre, y: y + 42, 0xB9ADBD, shown)
            }
        }
        context.restoreGState()

        if done > 0 { text(question, size: Self.fit(question, largest: 48, width: 900), x: 540, y: 1392, 0xF4EEF0, done) }
        context.setFillColor(Self.colour(0xF4EEF0, 0.14))
        context.fill(CGRect(x: 490, y: 1444, width: 100, height: 3))
        text(mark, size: Self.fit(mark, largest: 40, width: 800), x: 540, y: 1506, 0xF0B23E, 0.95)
        text(storeName, size: Self.fit(storeName, largest: 28, width: 800), x: 540, y: 1550, 0xB9ADBD, 0.9)
    }

    /// Uncovers the letter along its pen path, up to `progress` of the way, with a warm light at the tip.
    private func write(_ context: CGContext, _ cell: Cell, _ progress: CGFloat) {
        guard cell.length > 0, let first = cell.strokes.first?.first else {
            fill(context, cell.outline, Self.colour(0xF0B23E, progress))
            return
        }
        var left = cell.length * progress
        var tip = CGPoint(x: first.x, y: first.y)
        context.saveGState()
        context.addPath(cell.outline)
        context.clip()
        context.setStrokeColor(Self.colour(0xF0B23E))
        context.setLineCap(.round)
        strokes: for stroke in cell.strokes {
            for (from, to) in zip(stroke, stroke.dropFirst()) {
                guard left > 0 else { break strokes }
                let distance = hypot(to.x - from.x, to.y - from.y)
                let part = distance > 0 ? min(1, left / distance) : 1
                tip = CGPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part)
                // Wide enough to reach the letter's edge; the clip keeps it inside.
                context.setLineWidth((from.r + to.r) * 1.35 + cell.size * 0.016)
                context.move(to: CGPoint(x: from.x, y: from.y))
                context.addLine(to: tip)
                context.strokePath()
                left -= distance
            }
        }
        context.restoreGState()
        glow(context, tip, cell.size * 0.16, 0xFFE2A0, 0.95)
    }

    private func fill(_ context: CGContext, _ path: CGPath, _ colour: CGColor) {
        context.setFillColor(colour)
        context.addPath(path)
        context.fillPath()
    }

    private func glow(_ context: CGContext, _ centre: CGPoint, _ radius: CGFloat, _ hex: UInt32, _ alpha: CGFloat) {
        let stops = (0...8).map { CGFloat($0) / 8 }
        let colours = stops.map { Self.colour(hex, alpha * (1 - $0) * (1 - $0)) }
        guard let gradient = CGGradient(colorsSpace: Self.space, colors: colours as CFArray, locations: stops) else { return }
        context.drawRadialGradient(gradient, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: radius, options: [])
    }

    /// Text centred on x, standing on the baseline y.
    private func text(_ string: String, size: CGFloat, x: CGFloat, y: CGFloat, _ hex: UInt32, _ alpha: CGFloat = 1, tracking: CGFloat = 0) {
        let font = Self.font(size)
        let line = NSAttributedString(string: string, attributes: [
            .font: font, .kern: tracking, .foregroundColor: UIColor(cgColor: Self.colour(hex, alpha)),
        ])
        line.draw(at: CGPoint(x: x - (line.size().width - tracking) / 2, y: y - font.ascender))
    }

    private static let space = CGColorSpace(name: CGColorSpace.sRGB)!

    private static func colour(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }

    private static func font(_ size: CGFloat) -> UIFont { UIFont(descriptor: Typo.descriptor(Typo.displayName, weight: 700), size: size) }

    private static func width(_ string: String, _ size: CGFloat, tracking: CGFloat = 0) -> CGFloat {
        (string as NSString).size(withAttributes: [.font: font(size), .kern: tracking]).width
    }

    private static func fit(_ string: String, largest: CGFloat, width limit: CGFloat, tracking: CGFloat = 0) -> CGFloat {
        let natural = width(string, largest, tracking: tracking)
        return natural > limit ? (largest * limit / natural).rounded(.down) : largest
    }

    private static func ease(_ value: Double) -> CGFloat {
        let t = min(1, max(0, value))
        return CGFloat(t * t * (3 - 2 * t))
    }
}

/// Pen paths from scripts/build_letter_strokes.py: per letter, strokes of [x, y, half width, …] in 1000 units per em.
private enum LetterStrokes {
    static let all: [String: [[Int]]] = {
        guard let url = Bundle.main.url(forResource: "letter_strokes", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let map = try? JSONDecoder().decode([String: [[Int]]].self, from: data) else { return [:] }
        return map
    }()
}
