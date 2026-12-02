import Foundation

public struct TracePoint: Hashable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

/// Judges a finger trace against sample points taken from inside a glyph outline.
public enum TraceMath {
    private static func near(_ point: TracePoint, _ cloud: [TracePoint], radius: Double) -> Bool {
        let limit = radius * radius
        for other in cloud {
            let dx = other.x - point.x
            let dy = other.y - point.y
            if dx * dx + dy * dy <= limit { return true }
        }
        return false
    }

    /// Share of the glyph's sample points that the stroke passed close to.
    public static func coverage(target: [TracePoint], stroke: [TracePoint], radius: Double) -> Double {
        guard !target.isEmpty, !stroke.isEmpty else { return 0 }
        let hit = target.filter { near($0, stroke, radius: radius) }.count
        return Double(hit) / Double(target.count)
    }

    /// Share of the stroke that wandered away from the glyph.
    public static func stray(target: [TracePoint], stroke: [TracePoint], radius: Double) -> Double {
        guard !target.isEmpty, !stroke.isEmpty else { return 1 }
        let off = stroke.filter { !near($0, target, radius: radius) }.count
        return Double(off) / Double(stroke.count)
    }

    public static func passes(
        target: [TracePoint],
        stroke: [TracePoint],
        radius: Double,
        minCoverage: Double = 0.7,
        maxStray: Double = 0.35
    ) -> Bool {
        coverage(target: target, stroke: stroke, radius: radius) >= minCoverage
            && stray(target: target, stroke: stroke, radius: radius) <= maxStray
    }
}
