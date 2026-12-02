import Foundation

/// 1.41 (his pick): his own words on an expense ("birthday", "garden"), kept as one text of
/// lower-case words separated by commas.
public enum Tags {
    /// Words typed with commas, spaces or "#": "Birthday, #Garden gift" → ["birthday", "garden", "gift"]. Each once.
    public static func parse(_ text: String) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        let separators = CharacterSet(charactersIn: ", ;\n\t")
        for piece in text.components(separatedBy: separators) {
            let word = piece.trimmingCharacters(in: CharacterSet(charactersIn: "#").union(.whitespaces)).lowercased()
            if !word.isEmpty, seen.insert(word).inserted { out.append(word) }
        }
        return out
    }

    /// The stored text: "birthday,garden".
    public static func stored(_ tags: [String]) -> String { tags.joined(separator: ",") }

    /// What is typed in the field: "birthday, garden".
    public static func shown(_ stored: String) -> String { parse(stored).joined(separator: ", ") }

    /// The words he used most before, for suggestions (most often first, then alphabetical).
    public static func popular(_ allStored: [String], limit: Int = 8) -> [String] {
        var count: [String: Int] = [:]
        for text in allStored { for t in parse(text) { count[t, default: 0] += 1 } }
        return count.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.prefix(limit).map(\.key)
    }
}

/// One tag's sum in kronor.
public struct TagTotal: Identifiable, Equatable, Sendable {
    public var name: String
    public var count: Int
    public var kronor: Double
    public var id: String { name }
}

extension Statistics {
    /// Each tag with its count and kronor, the dearest first. An expense with two tags counts in both.
    public static func byTag(_ items: [Spend], rates: RateTable, calendar: Calendar) -> [TagTotal] {
        var groups: [String: TagTotal] = [:]
        for s in items {
            let kronor = rates.kronor(s, calendar: calendar) ?? 0
            for tag in s.tags {
                var t = groups[tag] ?? TagTotal(name: tag, count: 0, kronor: 0)
                t.count += 1
                t.kronor += kronor
                groups[tag] = t
            }
        }
        return groups.values.sorted { ($0.kronor, $1.name) > ($1.kronor, $0.name) }
    }
}
