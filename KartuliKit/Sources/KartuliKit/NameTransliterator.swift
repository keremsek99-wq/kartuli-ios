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
