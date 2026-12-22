import CryptoKit
import Foundation

/// 1.57: one photo of an entry, as the handover file names it.
public struct HandoverPhoto: Equatable, Sendable {
    public var file: String
    public var kind: ShotKind

    public init(file: String, kind: ShotKind) {
        self.file = file
        self.kind = kind
    }
}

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
    /// 1.47: paid with the card. Since 1.58 those go under a key of their own (`cardItems`), never among the cash.
    public var paidByCard: Bool
    /// 1.57: the photo files sent with it; empty = no `photos` key.
    public var photos: [HandoverPhoto] = []
    /// 1.58: the place he picked (a shop, a café); "" = none. Steward compares it with the name on the bank row.
    public var shop: String = ""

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

    // MARK: 1.57 · photos

    public static func photosFolderName(year: Int, month: Int) -> String {
        "AMS Manual Expenses \(monthKey(year: year, month: month)) photos"
    }

    /// The same photo of the same entry has the same name on every send.
    public static func photoName(id: String, photo: Data) -> String {
        let hex = SHA256.hash(data: photo).prefix(8).map { String(format: "%02x", $0) }.joined()
        return "\(id)-\(hex).jpg"
    }

    /// An entry's photos with their names: receipts first, then keepsakes, each in their own order.
    /// The same picture twice is one file, listed once.
    public static func photos(of set: PhotoSet, id: String) -> [(entry: HandoverPhoto, data: Data)] {
        var seen: Set<String> = []
        var out: [(entry: HandoverPhoto, data: Data)] = []
        for kind in [ShotKind.receipt, .keepsake] {
            for shot in set[kind] where !shot.photo.isEmpty {
                let name = photoName(id: id, photo: shot.photo)
                if seen.insert(name).inserted { out.append((HandoverPhoto(file: name, kind: kind), shot.photo)) }
            }
        }
        return out
    }

    /// True only for names made by `photoName`: 32 hex letters, "-", 16 hex letters, ".jpg".
    public static func isPhotoName(_ name: String) -> Bool {
        name.range(of: "^[0-9a-f]{32}-[0-9a-f]{16}\\.jpg$", options: .regularExpression) != nil
    }

    /// The files of a photos folder that may be removed: our own names that the new file does not name.
    public static func stalePhotos(inFolder names: [String], keeping: Set<String>) -> [String] {
        names.filter { isPhotoName($0) && !keeping.contains($0) }
    }

    /// The line after sending. `entries` = all of them, `cards` = how many of those were paid by card.
    /// `incomplete` = entries with a photo that could not be sent.
    public static func sentLine(entries: Int, cards: Int = 0, receipts: Int, keepsakes: Int, incomplete: Int, month: String) -> String {
        func n(_ count: Int, _ one: String, _ many: String) -> String { "\(count) \(count == 1 ? one : many)" }
        var parts = [n(entries, "entry", "entries") + (cards > 0 ? " (\(cards) paid by card)" : "")]
        if receipts > 0 { parts.append(n(receipts, "receipt", "receipts")) }
        if keepsakes > 0 { parts.append(n(keepsakes, "photo", "photos")) }
        let last = parts.removeLast()
        let list = parts.isEmpty ? last : parts.joined(separator: ", ") + " and " + last
        var line = "Sent \(list) for \(month) to Steward"
        if incomplete > 0 {
            line += ". Not every photo could be sent for \(n(incomplete, "entry", "entries")). Send again to try once more."
        }
        return line
    }

    /// Does this expense go into that month's file? Not when it is 0. 1.58: paid by card goes too, apart from the cash.
    public static func goes(_ e: HandoverExpense, year: Int, month: Int) -> Bool {
        let c = calendar.dateComponents([.year, .month], from: e.date)
        return c.year == year && c.month == month && minor(e.amount, currency: e.currency) > 0
    }

    /// The file's bytes and how many entries it holds (`count` = all, `cards` = those paid by card). Entries of other months and of
    /// amount 0 are left out. 1.58: what was paid by card stands under `cardItems`, a key an older Steward does not read, so it
    /// can never take one for a cash cost: the bank file already has the money.
    public static func build(year: Int, month: Int, expenses: [HandoverExpense], sentAt: Date,
                             device: String = "iPhone") -> (data: Data, count: Int, cards: Int) {
        let cal = calendar
        let day = DateFormatter()
        day.calendar = cal; day.timeZone = cal.timeZone
        day.locale = Locale(identifier: "en_US_POSIX"); day.dateFormat = "yyyy-MM-dd"
        let stamp = ISO8601DateFormatter()
        stamp.timeZone = TimeZone(identifier: "UTC")
        stamp.formatOptions = [.withInternetDateTime]

        let kept = expenses.filter { goes($0, year: year, month: month) }.sorted {
            let a = day.string(from: $0.date), b = day.string(from: $1.date)
            return a != b ? a < b : ($0.title, stableID($0)) < ($1.title, stableID($1))
        }
        func item(_ e: HandoverExpense) -> [String: Any] {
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
            if !e.photos.isEmpty {
                let ordered = e.photos.filter { $0.kind == .receipt } + e.photos.filter { $0.kind == .keepsake }
                d["photos"] = ordered.map { ["file": $0.file, "kind": $0.kind.rawValue] }
            }
            if let sek = e.sek, e.currency != "SEK" { d["sekMinor"] = minor(sek, currency: "SEK") }
            if e.paidByCard {
                d["payment"] = "card"
                let shop = e.shop.trimmingCharacters(in: .whitespacesAndNewlines)
                if !shop.isEmpty { d["shop"] = shop }
            }
            return d
        }
        let cards = kept.filter(\.paidByCard)
        var root: [String: Any] = [
            "format": "ams-handover", "version": 1, "source": "manual-expenses",
            "month": monthKey(year: year, month: month), "sentAt": stamp.string(from: sentAt),
            "device": device, "items": kept.filter { !$0.paidByCard }.map(item),
        ]
        if !cards.isEmpty { root["cardItems"] = cards.map(item) }
        let data = (try? JSONSerialization.data(withJSONObject: root,
                    options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])) ?? Data()
        return (data, kept.count, cards.count)
    }
}
