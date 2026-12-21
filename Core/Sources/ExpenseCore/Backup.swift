import Foundation

/// 1.38: a backup of every expense as one file (kept by the owner in Files / iCloud Drive).
public struct BackupExpense: Codable, Equatable, Sendable {
    public var title: String
    public var amount: Double
    public var currency: String
    public var date: Date
    public var timeZoneID: String
    public var place: String
    public var heard: String
    public var createdAt: Date
    public var category: String
    public var consumer: String
    public var payment: String
    public var latitude: Double?
    public var longitude: Double?
    public var locationAccuracy: Double?
    public var visitedPlace: String
    public var photo: Data?
    public var photoThumb: Data?
    /// 1.41: his tags ("birthday,garden"); nil in a backup made before 1.41.
    public var tags: String?
    /// 1.45: the receipt's items (see `ReceiptItems`); nil in a backup made before 1.45.
    public var items: String?
    /// 1.49: the line inside the category; nil in a backup made before 1.49.
    public var line: String?
    /// 1.56: the other photos (see `PhotoSet`) and the first keepsake's small copy; nil before 1.56.
    public var morePhotos: Data?
    public var keepsakeThumb: Data?

    public init(title: String, amount: Double, currency: String, date: Date, timeZoneID: String, place: String,
                heard: String, createdAt: Date, category: String, consumer: String, payment: String,
                latitude: Double?, longitude: Double?, locationAccuracy: Double?, visitedPlace: String,
                photo: Data?, photoThumb: Data?, tags: String? = nil, items: String? = nil, line: String? = nil,
                morePhotos: Data? = nil, keepsakeThumb: Data? = nil) {
        self.line = line
        self.morePhotos = morePhotos; self.keepsakeThumb = keepsakeThumb
        self.title = title; self.amount = amount; self.currency = currency; self.date = date
        self.timeZoneID = timeZoneID; self.place = place; self.heard = heard; self.createdAt = createdAt
        self.category = category; self.consumer = consumer; self.payment = payment
        self.latitude = latitude; self.longitude = longitude; self.locationAccuracy = locationAccuracy
        self.visitedPlace = visitedPlace; self.photo = photo; self.photoThumb = photoThumb; self.tags = tags; self.items = items
    }

    /// Two copies of one expense have the same key: when it was logged (to the millisecond),
    /// what it was, how much.
    public var key: String {
        "\(Int((createdAt.timeIntervalSince1970 * 1000).rounded()))|\(title)|\(amount)|\(currency)"
    }
}

public struct BackupFile: Codable, Equatable, Sendable {
    public static let format = 1
    public var format: Int
    public var savedAt: Date
    public var expenses: [BackupExpense]

    public init(savedAt: Date, expenses: [BackupExpense]) {
        self.format = Self.format
        self.savedAt = savedAt
        self.expenses = expenses
    }
}

public enum Backup {
    public enum Failure: Error, Equatable { case notABackup, newerFormat }

    public static func encode(_ file: BackupFile) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(file)
    }

    public static func decode(_ data: Data) throws -> BackupFile {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        guard let file = try? decoder.decode(BackupFile.self, from: data) else { throw Failure.notABackup }
        guard file.format <= BackupFile.format else { throw Failure.newerFormat }
        return file
    }

    /// The expenses of the backup that the phone does not have yet (restoring never changes or
    /// removes what is already there), each only once.
    public static func missing(in file: BackupFile, existingKeys: Set<String>) -> [BackupExpense] {
        var seen = existingKeys
        return file.expenses.filter { seen.insert($0.key).inserted }
    }

    /// "Never", "Today", "3 days ago" — and whether it is time for a new one (14 days or more).
    public static func age(of last: Date?, now: Date, calendar: Calendar) -> (days: Int?, overdue: Bool) {
        guard let last else { return (nil, true) }
        let days = max(0, calendar.dateComponents([.day], from: calendar.startOfDay(for: last),
                                                  to: calendar.startOfDay(for: now)).day ?? 0)
        return (days, days >= 14)
    }
}
