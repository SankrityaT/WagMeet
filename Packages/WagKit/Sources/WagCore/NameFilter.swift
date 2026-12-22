import Foundation

/// The only free text one person's phone can put on another's is a dog's name and a park's
/// name, and both pass through here twice: when typed, and again when received, because the
/// sending phone may not be running our app at all.
///
/// Carried over from Yolkling, where the token and substring split was worked out: words that
/// live inside ordinary ones match whole tokens only.
public enum NameFilter {
    public enum Verdict: Equatable, Sendable { case ok, empty, tooLong, blocked }

    public static func check(_ raw: String, max: Int = DogTag.maxName) -> Verdict {
        let text = tidy(raw)
        guard !text.isEmpty else { return .empty }
        guard text.count <= max, text.utf8.count <= max * 6 else { return .tooLong }
        // "1" reads as both i and l, so both readings are checked rather than guessed.
        for reading in [text, text.replacingOccurrences(of: "1", with: "i"), text.replacingOccurrences(of: "1", with: "l")]
        where isBlocked(reading) { return .blocked }
        // A phone number, address or link has no business in a dog's name.
        if text.filter(\.isNumber).count >= 5 || text.contains("@") || text.contains("/") { return .blocked }
        return .ok
    }

    /// One line, no control or direction-flipping characters, single spaces.
    public static func tidy(_ raw: String) -> String {
        raw.split(whereSeparator: \.isWhitespace).map { word in
            String(String.UnicodeScalarView(word.unicodeScalars.filter { scalar in
                switch scalar.properties.generalCategory {
                case .control, .format, .privateUse, .surrogate, .unassigned: false
                default: true
                }
            }))
        }
        .filter { !$0.isEmpty }
        .joined(separator: " ")
    }

    private static func isBlocked(_ text: String) -> Bool {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        var plain = ""
        for character in folded {
            if let letter = lookalikes[character] { plain.append(letter) } else { plain.append(character.isLetter ? character : " ") }
        }
        let tokens = plain.split(separator: " ").map(String.init)
        let joined = tokens.joined()
        if tokens.contains(where: { words.contains($0) || words.contains(squash($0)) }) { return true }
        if words.contains(joined) || words.contains(squash(joined)) { return true }
        return anywhere.contains { joined.contains($0) || squash(joined).contains($0) }
    }

    private static func squash(_ text: String) -> String {
        text.reduce(into: "") { if $0.last != $1 { $0.append($1) } }
    }

    private static let lookalikes: [Character: Character] = [
        "@": "a", "4": "a", "3": "e", "!": "i", "0": "o", "$": "s", "5": "s", "7": "t", "+": "t",
    ]
    private static let words: Set<String> = [
        "ass", "asshole", "arse", "bastard", "bitch", "bollocks", "cock", "coon", "cum", "cunt", "dick", "dyke", "fag",
        "faggot", "fuck", "fucker", "hoe", "jizz", "nazi", "nigga", "nigger", "piss", "prick", "pussy", "rape", "rapist",
        "retard", "retarded", "shit", "slut", "spic", "tit", "tits", "twat", "wank", "whore",
    ]
    private static let anywhere: Set<String> = ["faggot", "nigger", "nigga", "rapist", "kkk", "hitler", "fuck"]
}
