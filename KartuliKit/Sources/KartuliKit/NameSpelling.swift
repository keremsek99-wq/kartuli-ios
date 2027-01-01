import Foundation

/// A name typed in Latin letters, spelled in Mkhedruli for the name card. Unlike `NameTransliterator`, which gives a
/// learner one best guess, this asks: where the Latin spelling does not say which sound is meant (c, j, q, w, x and
/// pairs such as ch or gh) the part stays open until the person picks.
public struct NameSpelling: Equatable, Sendable {
    public struct Part: Equatable, Sendable {
        /// What was typed, lowercased ("c", "ch"), or the Georgian letter itself for a part with one reading.
        public let source: String
        /// Georgian spellings to choose from, likeliest first. "" means the letters are silent.
        public let options: [String]
        /// True when the person has to choose; false for a letter that has a default and can only be switched.
        public let asks: Bool
        /// Index into `options`, nil while a choice is open.
        public var picked: Int?
        /// A space or hyphen between two names.
        public var isBreak: Bool { options.isEmpty }
        /// Letters of the chosen spelling; empty while open, silent, or a break.
        public var glyphs: [String] { picked.map { options[$0].map { String($0) } } ?? [] }
        public var isOpen: Bool { asks && picked == nil }
    }

    public private(set) var parts: [Part]

    /// - Parameters:
    ///   - language: the device's language code. It only orders the options and reads the unambiguous letters.
    ///   - previous: choices to keep while the person goes on typing.
    public init(_ name: String, language: String? = nil, keeping previous: NameSpelling? = nil) {
        let lowered = (language == "tr" ? name.lowercased(with: Locale(identifier: "tr")) : name.lowercased())
            .precomposedStringWithCanonicalMapping
        let chars = Array(lowered)
        var parts: [Part] = []
        var run = ""

        func flush() {
            for glyph in NameTransliterator.glyphs(for: run, language: language) {
                let family = NameTransliterator.families.first { $0.contains(glyph) } ?? [glyph]
                parts.append(Part(source: glyph, options: [glyph] + family.filter { $0 != glyph }, asks: false, picked: 0))
            }
            run = ""
        }

        var index = 0
        while index < chars.count {
            if chars[index].isWhitespace || chars[index] == "-" {
                flush()
                if let last = parts.last, !last.isBreak {
                    parts.append(Part(source: " ", options: [], asks: false, picked: nil))
                }
                index += 1
                continue
            }
            let rest = String(chars[index...])
            if let match = Self.ambiguous.first(where: { rest.hasPrefix($0.source) }) {
                flush()
                let end = index + match.source.count
                let first = Self.likeliest(match.source, before: end < chars.count ? chars[end] : nil, language: language)
                var options = match.options
                if let first, let at = options.firstIndex(of: first) { options.insert(options.remove(at: at), at: 0) }
                parts.append(Part(source: match.source, options: options, asks: true, picked: nil))
                index = end
                continue
            }
            run.append(chars[index])
            index += 1
        }
        flush()
        if parts.last?.isBreak == true { parts.removeLast() }

        // Keep what was picked for the part of the name that has not changed.
        if let previous {
            for (at, old) in previous.parts.enumerated() {
                guard at < parts.count, parts[at].source == old.source, parts[at].asks == old.asks else { break }
                if let picked = old.picked, old.options.indices.contains(picked) {
                    parts[at].picked = parts[at].options.firstIndex(of: old.options[picked]) ?? parts[at].picked
                }
            }
        }
        self.parts = parts
    }

    /// The name in Georgian, one array of letters per word.
    public var words: [[String]] {
        parts.split(whereSeparator: \.isBreak).map { $0.flatMap(\.glyphs) }.filter { !$0.isEmpty }
    }

    public var text: String { words.map { $0.joined() }.joined(separator: " ") }

    /// Every open choice has been made and there is something to write.
    public var isComplete: Bool { !words.isEmpty && !parts.contains(where: \.isOpen) }

    /// Positions of the parts the person has to decide.
    public var questions: [Int] { parts.indices.filter { parts[$0].asks } }

    public mutating func pick(_ option: Int, for part: Int) {
        guard parts.indices.contains(part), parts[part].options.indices.contains(option) else { return }
        parts[part].picked = option
    }

    /// Switch a letter that has look-alike sounds to the next one (კ → ქ → ყ).
    public mutating func cycle(_ part: Int) {
        guard parts.indices.contains(part), !parts[part].asks, parts[part].options.count > 1 else { return }
        parts[part].picked = ((parts[part].picked ?? 0) + 1) % parts[part].options.count
    }

    /// Longest first, so "sch" is not read as s + ch.
    static let ambiguous: [(source: String, options: [String])] = [
        ("tsch", ["ჩ", "ჭ"]), ("sch", ["შ", "სკ", "სხ"]), ("tch", ["ჩ", "ჭ"]), ("tth", ["თ", "ტ"]), ("cqu", ["კ", "კვ", "ქ"]),
        ("ch", ["ჩ", "ჭ", "კ", "ხ", "შ"]), ("sh", ["შ", "სჰ"]), ("kh", ["ხ", "ქ", "კ"]),
        ("ts", ["ც", "წ", "ტს"]), ("tz", ["ც", "წ", "ტზ"]), ("dz", ["ძ", "დზ"]), ("gh", ["ღ", "გ", ""]), ("zh", ["ჟ", "ზჰ"]),
        ("th", ["თ", "ტ", "ს", "თჰ"]), ("ph", ["ფ", "პ"]), ("ck", ["კ", "ქ"]), ("cc", ["კ", "ქ", "ჩ", "ქს"]),
        ("qu", ["კვ", "ქვ", "კ", "ქ"]),
        ("c", ["კ", "ქ", "ს", "ჩ", "ჯ", "ც"]), ("j", ["ჯ", "ჟ", "ი", "ხ"]), ("q", ["კ", "ქ", "ყ"]),
        ("w", ["უ", "ვ"]), ("x", ["ქს", "კს", "გზ", "ზ", "ხ"]),
    ]

    /// Which option to list first. It is still the person who picks.
    private static func likeliest(_ source: String, before next: Character?, language: String?) -> String? {
        let soft = next.map { "eiyéèíìêë".contains($0) } ?? false
        switch (source, language) {
        case ("c", "tr"): return "ჯ"
        case ("c", "it") where soft, ("cc", "it") where soft: return "ჩ"
        case ("c", "de") where soft: return "ც"
        case ("c", _) where soft: return "ს"
        case ("j", "es"): return "ხ"
        case ("j", "de"): return "ი"
        case ("j", "fr"), ("j", "pt"), ("j", "tr"): return "ჟ"
        case ("w", "de"), ("w", "tr"): return "ვ"
        case ("ch", "de"): return "ხ"
        case ("ch", "it"): return "კ"
        case ("ch", "fr"), ("ch", "pt"): return "შ"
        case ("qu", "es"): return "კ"
        case ("gh", "it"): return "გ"
        default: return nil
        }
    }
}

/// What the letters are called in Georgian, romanized the way the course writes sounds (k’ is the sharp k).
public enum LetterNames {
    public static let all: [String: String] = [
        "ა": "ani", "ბ": "bani", "გ": "gani", "დ": "doni", "ე": "eni", "ვ": "vini", "ზ": "zeni", "თ": "tani",
        "ი": "ini", "კ": "k’ani", "ლ": "lasi", "მ": "mani", "ნ": "nari", "ო": "oni", "პ": "p’ari", "ჟ": "zhani",
        "რ": "rae", "ს": "sani", "ტ": "t’ari", "უ": "uni", "ფ": "pari", "ქ": "kani", "ღ": "ghani", "ყ": "q’ari",
        "შ": "shini", "ჩ": "chini", "ც": "tsani", "ძ": "dzili", "წ": "ts’ili", "ჭ": "ch’ari", "ხ": "khani",
        "ჯ": "jani", "ჰ": "hae",
    ]

    /// The course's entry for a letter: its sound and a hint such as "as in father".
    public static let letters: [String: Letter] = Dictionary(
        Curriculum.lessons.flatMap(\.letters).map { ($0.glyph, $0) }, uniquingKeysWith: { first, _ in first }
    )

    /// "ქს" → "ks".
    public static func sound(of spelling: String) -> String {
        spelling.map { letters[String($0)]?.latin ?? String($0) }.joined()
    }
}
