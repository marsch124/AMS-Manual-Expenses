import Foundation

/// 1.48: the category list AMS Financial Steward writes ("Steward categories.json", schema v1).
/// The app only reads it.
public enum StewardCategories {
    public static let fileName = "Steward categories.json"

    /// The names in Steward's order; nil when the file is not this format, not version 1, or has no names.
    public static func parse(_ data: Data) -> [String]? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              root["format"] as? String == "ams-categories",
              (root["version"] as? Int) == 1,
              let raw = root["categories"] as? [Any] else { return nil }
        var seen = Set<String>(), out: [String] = []
        for case let item as String in raw {
            let name = item.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, seen.insert(key(name)).inserted else { continue }
            out.append(name)
        }
        return out.isEmpty ? nil : out
    }

    /// 1.49: the lines of each category (`"lines": {"Fika": ["Cafés","Bakery"]}`), keyed by the category name as
    /// in `categories`. Empty when the file has none (older files): no line pick then.
    public static func parseLines(_ data: Data) -> [String: [String]] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              root["format"] as? String == "ams-categories",
              let raw = root["lines"] as? [String: Any] else { return [:] }
        var out: [String: [String]] = [:]
        for (name, value) in raw {
            guard let list = value as? [Any] else { continue }
            var seen = Set<String>(), lines: [String] = []
            for case let item as String in list {
                let l = item.trimmingCharacters(in: .whitespacesAndNewlines)
                if !l.isEmpty, seen.insert(key(l)).inserted { lines.append(l) }
            }
            if !lines.isEmpty { out[name] = lines }
        }
        return out
    }

    /// The lines of one category (matched without capitals and accents); [] = none.
    public static func lines(of category: String, in all: [String: [String]]) -> [String] {
        if let l = all[category] { return l }
        let k = key(category)
        return all.first { key($0.key) == k }?.value ?? []
    }

    /// The line to keep after the category changed: the same line when the new category has it, else "".
    public static func keptLine(_ line: String, category: String, in all: [String: [String]]) -> String {
        let k = key(line)
        return lines(of: category, in: all).first { key($0) == k } ?? ""
    }

    /// 1.60: the line for a new expense copied from an old one (the quick buttons, Same again): the old line
    /// when Steward still has it; else the category's only line, when it has just one; else none.
    /// No file to compare with (`all` empty): the old line stays.
    public static func fittedLine(_ line: String, category: String, in all: [String: [String]]) -> String {
        guard !all.isEmpty else { return line }
        let kept = keptLine(line, category: category, in: all)
        let offered = lines(of: category, in: all)
        return kept.isEmpty && offered.count == 1 ? offered[0] : kept
    }

    /// 1.61 (his ask): the line after he chose a category: the same line when the category has it, else its
    /// only line when it has just one, else none. No file to compare with: none.
    public static func chosenLine(_ line: String, category: String, in all: [String: [String]]) -> String {
        all.isEmpty ? "" : fittedLine(line, category: category, in: all)
    }

    /// A name compared without capitals and accents.
    public static func key(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en"))
    }

    /// True when the app's list is not exactly Steward's (same names, same order, spelled the same).
    public static func differs(current: [String], steward: [String]) -> Bool {
        current != steward
    }

    /// One of his old names that expenses still use and that Steward's list does not have.
    public struct Old: Equatable, Sendable {
        public let name: String
        public let count: Int
        /// The Steward name suggested as its new home; nil = none (it stays as it is unless he chooses).
        public let suggested: String?
    }

    /// Built-in alias: Café and Coffee go to Fika, when Steward has Fika.
    static let aliases: [String: String] = ["cafe": "fika", "coffee": "fika"]

    /// The old names (in use, not in Steward's list) with a suggested home each.
    /// `inUse` is how many expenses carry each name; a name nobody uses needs no home.
    public static func plan(current: [String], steward: [String], inUse: [String: Int]) -> [Old] {
        let stewardKeys = Dictionary(steward.map { (key($0), $0) }, uniquingKeysWith: { a, _ in a })
        var names = current
        for name in inUse.keys.sorted() where !names.contains(name) { names.append(name) }
        var out: [Old] = []
        for name in names {
            let count = inUse[name] ?? 0
            guard count > 0, !name.isEmpty else { continue }
            let k = key(name)
            if let same = stewardKeys[k] {
                // Same name in another spelling: it needs the Steward spelling.
                if same != name { out.append(Old(name: name, count: count, suggested: same)) }
                continue
            }
            var home: String?
            if let alias = aliases[k], let fika = stewardKeys[alias] { home = fika }
            out.append(Old(name: name, count: count, suggested: home))
        }
        return out
    }
}
