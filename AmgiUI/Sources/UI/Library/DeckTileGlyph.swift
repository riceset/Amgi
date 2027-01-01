//
//  DeckTileGlyph.swift
//  UI
//
//  Created by Vladimir Gusev on 14.05.2026.
//

public import SwiftUI
import Theme

/// Computes the per-deck tile glyph + tint for the Library deck row.
/// Pure function over the deck name + palette. Internal — exposed only
/// to `@testable` consumers and `DeckListRowView`'s private subviews.
enum DeckTileGlyph {
    struct Resolved: Equatable, Sendable {
        let display: String
        let mode: Mode

        enum Mode: Equatable, Sendable {
            case emoji
            case letter(tint: Color)
            case monogram(tint: Color)
        }
    }

    static func resolve(deckName: String, palette: Palette) -> Resolved {
        let trimmed = deckName.trimmingCharacters(in: .whitespacesAndNewlines)
        if palette.deckGlyph == .monogram {
            // Strip a leading emoji (and following space) so "📚 Books" → "B".
            var name = trimmed
            if let first = name.first, isEmojiPresentation(first) {
                name = String(name.dropFirst()).trimmingCharacters(in: .whitespaces)
            }
            return Resolved(
                display: abbreviation(from: name),
                mode: .monogram(tint: tint(for: trimmed, palette: palette))
            )
        }
        if let firstChar = trimmed.first, isEmojiPresentation(firstChar) {
            return Resolved(display: String(firstChar), mode: .emoji)
        }
        return Resolved(
            display: abbreviation(from: trimmed),
            mode: .letter(tint: tint(for: trimmed, palette: palette))
        )
    }

    private static func isEmojiPresentation(_ c: Character) -> Bool {
        guard let first = c.unicodeScalars.first, first.properties.isEmoji else { return false }
        return first.properties.isEmojiPresentation
            || c.unicodeScalars.contains(where: { $0 == "\u{FE0F}" })
    }

    private static func abbreviation(from name: String) -> String {
        let words = name.split(separator: " ").prefix(2)
        let letters = words.compactMap { $0.first.map(String.init) }.joined().uppercased()
        return letters.isEmpty ? "?" : String(letters.prefix(2))
    }

    private static func tint(for name: String, palette: Palette) -> Color {
        let palette6: [Color] = [
            palette.cardStateNew,
            palette.cardStateLearning,
            palette.cardStateReview,
            palette.cardStateMature,
            palette.cardStateRelearn,
            palette.cardStateSuspended
        ]
        var hash = 5381
        for byte in name.utf8 {
            hash = ((hash << 5) &+ hash) &+ Int(byte)
        }
        return palette6[abs(hash) % palette6.count]
    }
}

extension EnvironmentValues {
    @Entry public var emojiProfile = "default"
}

public enum DeckEmoji {
    public static func key(profile: String, id: Int64) -> String {
        "deck.emoji.\(profile).\(id)"
    }

    public static func suggested(_ name: String) -> String {
        let leaf = name.components(separatedBy: "::").last ?? name
        if let first = leaf.first, valid(String(first)) { return String(first) }
        switch leaf.lowercased() {
        case "programação", "programming": return "🧑‍💻"
        case "matemática", "mathematics", "math": return "🧮"
        case "中文", "chinese": return "🀄️"
        case "swift": return "🐦"
        case "objective-c": return "🛠️"
        case "makefile": return "⚙️"
        default: return "📚"
        }
    }

    public static func valid(_ text: String) -> Bool {
        guard text.count == 1, let first = text.unicodeScalars.first, first.properties.isEmoji else { return false }
        return first.properties.isEmojiPresentation || text.unicodeScalars.contains("\u{FE0F}")
    }
}

public struct DeckEmojiLabel: View {
    @AppStorage private var symbol: String
    private let name: String

    public init(profile: String, id: Int64, name: String) {
        self.name = name
        _symbol = AppStorage(wrappedValue: "", DeckEmoji.key(profile: profile, id: id))
    }

    public var body: some View {
        Text(symbol.isEmpty ? DeckEmoji.suggested(name) : symbol)
            .accessibilityLabel(name)
    }
}
