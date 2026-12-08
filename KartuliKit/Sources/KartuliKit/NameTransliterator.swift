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

    /// Letters with one sound that diacritic folding would lose (Turkish ş is sh, not s) and the Cyrillic alphabet.
    private static let specials: [Character: String] = [
        "ş": "შ", "ç": "ჩ", "ğ": "ღ", "ı": "ი", "ö": "ო", "ü": "უ",
        "а": "ა", "б": "ბ", "в": "ვ", "г": "გ", "д": "დ", "е": "ე", "ё": "იო", "ж": "ჟ", "з": "ზ",
        "и": "ი", "й": "ი", "к": "კ", "л": "ლ", "м": "მ", "н": "ნ", "о": "ო", "п": "პ", "р": "რ",
        "с": "ს", "т": "ტ", "у": "უ", "ф": "ფ", "х": "ხ", "ц": "ც", "ч": "ჩ", "ш": "შ", "щ": "შჩ",
        "ы": "ი", "э": "ე", "ю": "იუ", "я": "ია", "ъ": "", "ь": "",
        // Ukrainian letters Russian does not have: і and ї are ი, є is იე, ґ is a hard g.
        "і": "ი", "ї": "ი", "є": "იე", "ґ": "გ"
    ]

    /// Cyrillic spelling rules for every device language: a final -ий / -ій / -ый is one ი, as Georgian
    /// writes it (Дмитрий -> დმიტრი, Андрій -> ანდრი).
    private static let cyrillicRules: [(String, String)] = [("[иіы]й(?=\\s|$)", "ი")]

    /// Turkish spelling: c is the j sound, and k, p, t are breathy, as Georgian writes Turkish names (ქემალ, თაქსიმი).
    private static let turkishSingles: [Character: String] = ["c": "ჯ", "k": "ქ", "p": "ფ", "t": "თ"]

    /// Italian and Spanish spelling rules that depend on the next letter (ci, gi, ge, qu…), applied in order
    /// before the letter-by-letter pass. Each hit is written straight in Georgian.
    private static let spellingRules: [String: [(String, String)]] = [
        "it": [
            ("sci(?=[aouàòù])", "შ"), ("sc(?=[eiéèìí])", "შ"),
            ("ch(?=[eiéèìí])", "კ"), ("gh(?=[eiéèìí])", "გ"),
            ("ci(?=[aouàòù])", "ჩ"), ("c(?=[eiéèìí])", "ჩ"),
            ("gi(?=[aouàòù])", "ჯ"), ("g(?=[eiéèìí])", "ჯ"),
            ("gli", "ლი"), ("gn", "ნი"), ("qu", "კვ"), ("z+", "ც"),
            ("(?<=[aeiouàèéìòù])s(?=[aeiouàèéìòù])", "ზ"), ("h", ""),
        ],
        "es": [
            ("ch", "ჩ"), ("gü", "გუ"), ("gu(?=[eiéí])", "გ"), ("qu(?=[eiéí])", "კ"),
            ("g(?=[eiéí])", "ხ"), ("j", "ხ"), ("c(?=[eiéí])", "ს"), ("z", "ს"),
            ("ll", "ლი"), ("ñ", "ნი"), ("h", ""),
        ],
        // German: sch, st- and sp- at the start, ch as in Bach (Chr- stays hard), z and tz are ც, ei and eu are
        // two sounds, ie is one, w is ვ, j is ი, s before a vowel is voiced, h after a vowel only lengthens it.
        "de": [
            ("tsch", "ჩ"), ("sch", "შ"), ("^st", "შტ"), ("^sp", "შპ"), ("^chr", "კრ"), ("ch", "ხ"), ("ck", "კ"),
            ("t+h", "ტ"), ("tz", "ც"), ("z", "ც"), ("ei", "აი"), ("ai", "აი"), ("eu", "ოი"), ("äu", "ოი"),
            ("ie", "ი"), ("ä", "ე"), ("ß", "ს"), ("w", "ვ"), ("j", "ი"), ("ph", "ფ"), ("qu", "კვ"),
            ("^s(?=[aeiouäöüy])", "ზ"), ("(?<=[aeiouäöüy])s(?=[aeiouäöüy])", "ზ"), ("(?<=[aeiouäöüy])h(?![aeiouäöüy])", ""),
        ],
        // Ukrainian: г is a soft h (Ганна -> ჰანა, Ольга -> ოლჰა); ґ stays a hard g.
        "uk": [("г", "ჰ")],
    ]

    /// - Parameter turkish: read the name with Turkish spelling rules (the learner's device is set to Turkish).
    public static func glyphs(for name: String, turkish: Bool) -> [String] {
        glyphs(for: name, language: turkish ? "tr" : nil)
    }

    /// - Parameter language: the device's language code. Turkish, Italian, Spanish, German and Ukrainian have their own
    ///   spelling rules (Turkish c is ჯ, Italian gi is ჯ, Spanish j is ხ, German sch is შ, Ukrainian г is ჰ); any other
    ///   language reads the name letter by letter.
    public static func glyphs(for name: String, language: String? = nil) -> [String] {
        let turkish = language == "tr"
        var lowered = (turkish ? name.lowercased(with: Locale(identifier: "tr")) : name.lowercased()).precomposedStringWithCanonicalMapping
        for (pattern, georgian) in cyrillicRules + (spellingRules[language ?? ""] ?? []) {
            lowered = lowered.replacingOccurrences(of: pattern, with: georgian, options: .regularExpression)
        }
        let chars = Array(lowered)
        var out: [String] = []
        var index = 0
        var lastSource: Character?
        while index < chars.count {
            let current = chars[index]
            // Already Georgian: written by a spelling rule above.
            if let scalar = current.unicodeScalars.first, (0x10D0...0x10FF).contains(scalar.value) {
                out.append(String(current))
                lastSource = nil
                index += 1
                continue
            }
            if index + 1 < chars.count {
                let pair = String([current, chars[index + 1]])
                if let hit = digraphs.first(where: { $0.0 == pair }) {
                    out.append(hit.1)
                    lastSource = nil
                    index += 2
                    continue
                }
            }
            let mapped: String?
            if let special = specials[current] {
                mapped = special
            } else {
                let folded = String(current).folding(options: .diacriticInsensitive, locale: nil).first ?? current
                mapped = (turkish ? turkishSingles[folded] : nil) ?? singles[folded]
            }
            if var mapped {
                // Cyrillic я, ю, ё after и are one sound, not two (Юлия -> იულია, not იულიია).
                if mapped.count > 1, mapped.hasPrefix("ი"), out.last == "ი" { mapped.removeFirst() }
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
