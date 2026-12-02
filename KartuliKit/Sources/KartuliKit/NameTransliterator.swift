import Foundation

/// A rough Latin-to-Mkhedruli spelling of a first name. Letter-based, not sound-based:
/// good enough to show a learner their name, wrong for names whose spelling hides the sound.
public enum NameTransliterator {
    private static let digraphs: [(String, String)] = [
        ("sh", "შ"), ("ch", "ჩ"), ("kh", "ხ"), ("th", "თ"), ("ph", "ფ"),
        ("ts", "ც"), ("dz", "ძ"), ("zh", "ჟ"), ("gh", "ღ")
    ]

    private static let singles: [Character: String] = [
        "a": "ა", "b": "ბ", "c": "კ", "d": "დ", "e": "ე", "f": "ფ", "g": "გ", "h": "ჰ",
        "i": "ი", "j": "ჯ", "k": "კ", "l": "ლ", "m": "მ", "n": "ნ", "o": "ო", "p": "პ",
        "q": "ქ", "r": "რ", "s": "ს", "t": "ტ", "u": "უ", "v": "ვ", "w": "ვ", "x": "ქს",
        "y": "ი", "z": "ზ"
    ]

    /// Letters a Latin letter could stand for. Spelling alone cannot tell a sharp sound from a breathy one
    /// (Turkish and German k is ქ, Russian and French k is კ), so the learner can switch by hand.
    public static let families: [[String]] = [
        ["კ", "ქ", "ყ"], ["პ", "ფ"], ["ტ", "თ"], ["ც", "წ"], ["ჩ", "ჭ"], ["გ", "ღ"], ["ჯ", "ჟ"], ["ჰ", "ხ"],
    ]

    /// The next letter in the same family, or the letter itself when it has no alternative.
    public static func alternative(to glyph: String) -> String {
        guard let family = families.first(where: { $0.contains(glyph) }), let index = family.firstIndex(of: glyph) else { return glyph }
        return family[(index + 1) % family.count]
    }

    public static func hasAlternative(_ glyph: String) -> Bool {
        families.contains { $0.contains(glyph) }
    }

    public static func glyphs(for name: String) -> [String] {
        let lowered = name.lowercased().folding(options: .diacriticInsensitive, locale: nil)
        let chars = Array(lowered)
        var out: [String] = []
        var index = 0
        var lastSource: Character?
        while index < chars.count {
            let current = chars[index]
            if index + 1 < chars.count {
                let pair = String([current, chars[index + 1]])
                if let hit = digraphs.first(where: { $0.0 == pair }) {
                    out.append(hit.1)
                    lastSource = nil
                    index += 2
                    continue
                }
            }
            if let mapped = singles[current] {
                // Georgian does not double letters the way English spelling does (Anna -> ანა).
                if lastSource != current {
                    out.append(contentsOf: mapped.map { String($0) })
                }
                lastSource = current
            } else {
                lastSource = nil
            }
            index += 1
        }
        return out
    }
}
