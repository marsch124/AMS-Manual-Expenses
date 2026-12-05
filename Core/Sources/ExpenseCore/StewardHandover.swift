import Foundation

/// One expense as the handover file needs it (pure values; the app fills them from its store).
public struct HandoverExpense: Equatable, Sendable {
    public var createdAt: Date
    public var heard: String
    public var date: Date
    public var title: String
    public var amount: Double
    public var currency: String
    public var category: String
    /// 1.49: the line inside the category (Steward's); "" = none.
    public var line: String
    public var who: String
    public var note: String
    public var tags: [String]
    public var hasPhoto: Bool
    /// Value in kronor when a rate is known (nil = none known).
    public var sek: Double?
    /// 1.47: paid with the card. Those are in the Swedbank file, so they never go to Steward.
    public var paidByCard: Bool

    public init(createdAt: Date, heard: String, date: Date, title: String, amount: Double, currency: String,
                category: String, who: String, note: String = "", tags: [String] = [],
                hasPhoto: Bool = false, sek: Double? = nil, paidByCard: Bool = false, line: String = "") {
        self.line = line
        self.createdAt = createdAt; self.heard = heard; self.date = date; self.title = title
        self.amount = amount; self.currency = currency; self.category = category; self.who = who
        self.note = note; self.tags = tags; self.hasPhoto = hasPhoto; self.sek = sek; self.paidByCard = paidByCard
    }
}

/// 1.46 (draft): the monthly file "Send to Steward" writes. Schema v1, see docs/spec.md.
public enum StewardHandover {
    public static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Stockholm") ?? .current
        return c
    }

    public static func monthKey(year: Int, month: Int) -> String { String(format: "%04d-%02d", year, month) }

    public static func fileName(year: Int, month: Int) -> String {
        "AMS Manual Expenses \(monthKey(year: year, month: month)).json"
    }

    /// Money in the currency's smallest unit (öre, cents); whole units for the few currencies without cents.
    public static func minor(_ amount: Double, currency: String) -> Int {
        let zero: Set<String> = ["JPY", "KRW", "ISK", "HUF", "CLP", "VND"]
        let factor: Double = zero.contains(currency.uppercased()) ? 1 : 100
        return Int((amount * factor).rounded())
    }

    /// Stable across sends and edits: made from what never changes after logging (the moment it was
    /// logged and the sentence as heard), never random. Two 64-bit FNV-1a hashes as 32 hex letters.
    public static func stableID(_ e: HandoverExpense) -> String {
        let text = "\(Int64((e.createdAt.timeIntervalSince1970 * 1000).rounded()))|\(e.heard)"
        func fnv(_ seed: UInt64) -> UInt64 {
            var h: UInt64 = 0xcbf29ce484222325 ^ seed
            for b in text.utf8 { h ^= UInt64(b); h = h &* 0x100000001b3 }
            return h
        }
        return String(format: "%016llx%016llx", fnv(0), fnv(0x9e3779b97f4a7c15))
    }

    /// The file's bytes and how many entries it holds. Entries of other months, of amount 0 and paid by card (they are in the bank file) are left out.
    public static func build(year: Int, month: Int, expenses: [HandoverExpense], sentAt: Date,
                             device: String = "iPhone") -> (data: Data, count: Int) {
        let cal = calendar
        let day = DateFormatter()
        day.calendar = cal; day.timeZone = cal.timeZone
        day.locale = Locale(identifier: "en_US_POSIX"); day.dateFormat = "yyyy-MM-dd"
        let stamp = ISO8601DateFormatter()
        stamp.timeZone = TimeZone(identifier: "UTC")
        stamp.formatOptions = [.withInternetDateTime]

        let kept = expenses.filter {
            let c = cal.dateComponents([.year, .month], from: $0.date)
            return !$0.paidByCard && c.year == year && c.month == month && minor($0.amount, currency: $0.currency) > 0
        }.sorted {
            let a = day.string(from: $0.date), b = day.string(from: $1.date)
            return a != b ? a < b : ($0.title, stableID($0)) < ($1.title, stableID($1))
        }
        let items: [[String: Any]] = kept.map { e in
            var d: [String: Any] = [
                "id": stableID(e),
                "date": day.string(from: e.date),
                "title": e.title,
                "amountMinor": minor(e.amount, currency: e.currency),
                "currency": e.currency,
                "category": e.category,
                "who": e.who,
                "note": e.note,
                "tags": e.tags,
                "hasPhoto": e.hasPhoto,
            ]
            if !e.line.isEmpty { d["line"] = e.line }
            if let sek = e.sek, e.currency != "SEK" { d["sekMinor"] = minor(sek, currency: "SEK") }
            return d
        }
        let root: [String: Any] = [
            "format": "ams-handover", "version": 1, "source": "manual-expenses",
            "month": monthKey(year: year, month: month), "sentAt": stamp.string(from: sentAt),
            "device": device, "items": items,
        ]
        let data = (try? JSONSerialization.data(withJSONObject: root,
                    options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])) ?? Data()
        return (data, kept.count)
    }
}
