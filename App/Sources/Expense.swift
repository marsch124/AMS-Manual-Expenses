import ExpenseCore
import Foundation
import SwiftData

@Model
final class Expense {
    var title: String = ""
    var amount: Double = 0
    var currency: String = "SEK"
    var date: Date = Date()
    /// Time zone the phone was in when the expense was logged.
    var timeZoneID: String = ""
    /// Place name from the phone's location, if known.
    var place: String = ""
    /// The sentence as it was dictated or typed.
    var heard: String = ""
    var createdAt: Date = Date()
    /// Since 1.3; "" = no category. A name from Settings › Categories.
    var category: String = ""
    /// Since 1.6: who the expense was for — one of the owner's own names (see `Consumers`) or Others.
    var consumer: String = ""
    /// Since 1.36: how it was paid, "Cash" or "Card"; "" (older expenses) counts as cash (see `Payment`).
    var payment: String = "Cash"
    /// Since 1.7: the GPS fix when it was logged (nil: none known, or logged before 1.7).
    var latitude: Double?
    var longitude: Double?
    /// Since 1.8: how sure the iPhone was about that fix, in metres.
    var locationAccuracy: Double?
    /// Since 1.7: the place visited, a name he chose on the check sheet; "" = none.
    var visitedPlace: String = ""
    /// Since 1.13: one photo (receipt or what was bought), JPEG, kept beside the store on the iPhone.
    @Attribute(.externalStorage) var photo: Data?
    /// Since 1.13: a small copy of the photo for the list rows.
    var photoThumb: Data?
    /// Since 1.41: his own words on the expense, lower case, separated by commas ("birthday,garden"; see `Tags`).
    var tags: String = ""
    /// Since 1.45: the receipt's items, one per line: name, price, English (see `ReceiptItems`); "" = none.
    var itemsText: String = ""
    /// Since 1.49: the line inside the category, a name from Steward's file (see `StewardCategories`); "" = none.
    var line: String = ""
    /// 1.60: copied from an old expense — the sheet fits the line to the list Steward has today.
    var fitsLine = false
    /// Since 1.56: every photo but the first receipt (more receipts, and keepsakes), together (see `PhotoSet`).
    @Attribute(.externalStorage) var morePhotos: Data?
    /// Since 1.56: the first keepsake's small copy, for the list rows when there is no receipt.
    var keepsakeThumb: Data?
    /// Since 1.59: Notes, in his own words; goes to Steward as "Our note". "" = none. (iCloud: `CD_notes`, live since 23 Dec 2026.)
    var notes: String = ""

    init(title: String, amount: Double, currency: String, date: Date, place: String, heard: String,
         category: String = "", consumer: String = Consumers.initial, payment: String = Payment.initial.rawValue,
         fix: Fix? = nil, visitedPlace: String = "") {
        self.category = category
        self.payment = payment
        self.consumer = consumer
        self.latitude = fix?.latitude
        self.longitude = fix?.longitude
        self.locationAccuracy = fix?.accuracy
        self.visitedPlace = visitedPlace
        self.title = title
        self.amount = amount
        self.currency = currency
        self.date = date
        self.timeZoneID = TimeZone.current.identifier
        self.place = place
        self.heard = heard
        self.createdAt = Date()
    }
}

extension Expense {
    /// What the statistics count.
    /// 1.36: how it was paid ("" from before 1.36 = cash).
    var paidBy: Payment { Payment(stored: payment) }

    var spend: Spend {
        Spend(title: title, amount: amount, currency: currency, date: date, category: category,
              place: visitedPlace, tags: Tags.parse(tags))
    }

    var fix: Fix? {
        guard let latitude, let longitude else { return nil }
        return Fix(latitude: latitude, longitude: longitude, accuracy: locationAccuracy)
    }

    /// 1.56: all its photos, receipts and keepsakes.
    var photoSet: PhotoSet {
        get { PhotoSet(first: photo, firstThumb: photoThumb, more: morePhotos) }
        set {
            let s = newValue.stored
            photo = s.first
            photoThumb = s.firstThumb
            morePhotos = s.more
            keepsakeThumb = s.keepsakeThumb
        }
    }

    /// 1.56: the small picture on its row — the receipt, else the first keepsake.
    var rowThumb: Data? { photoThumb ?? keepsakeThumb }

    /// What the place chooser learns from.
    var visit: Visit { Visit(place: visitedPlace, fix: fix, date: date) }

    /// A checked draft's answers written onto this expense (editing an existing one).
    func apply(_ d: Draft) {
        guard let amount = d.amount else { return }
        title = d.title.trimmingCharacters(in: .whitespaces).isEmpty ? "Expense" : d.title
        self.amount = amount
        currency = d.currency
        date = d.date
        category = d.category
        consumer = d.consumer
        payment = d.payment
        visitedPlace = d.visitedPlace
        // 1.35: a new position only when the place or the time was changed on the sheet.
        if d.settled {
            latitude = d.fix?.latitude
            longitude = d.fix?.longitude
            locationAccuracy = d.fix?.accuracy
        }
        // Review 1.56: photos are written only when they changed, so a small edit on one device never
        // overwrites photos added on another, nor sends all photos to iCloud again.
        if !d.photos.samePhotos(as: photoSet) { photoSet = d.photos }
        tags = Tags.stored(Tags.parse(d.tagsText))
        itemsText = d.itemsText
        line = d.line
        notes = d.storedNotes
    }
}

/// 1.19: everything a deleted expense had, so Undo can bring it back exactly.
struct DeletedExpense {
    let id = UUID()
    let title: String, amount: Double, currency: String, date: Date, timeZoneID: String
    let place: String, heard: String, createdAt: Date, category: String, consumer: String
    let payment: String, tags: String, itemsText: String, line: String, notes: String
    let fix: Fix?, visitedPlace: String, photo: Data?, photoThumb: Data?, morePhotos: Data?, keepsakeThumb: Data?

    init(_ e: Expense) {
        title = e.title; amount = e.amount; currency = e.currency; date = e.date; timeZoneID = e.timeZoneID
        place = e.place; heard = e.heard; createdAt = e.createdAt; category = e.category; consumer = e.consumer
        payment = e.payment; tags = e.tags; itemsText = e.itemsText; line = e.line; notes = e.notes
        fix = e.fix; visitedPlace = e.visitedPlace; photo = e.photo; photoThumb = e.photoThumb
        morePhotos = e.morePhotos; keepsakeThumb = e.keepsakeThumb
    }

    func restored() -> Expense {
        let e = Expense(title: title, amount: amount, currency: currency, date: date, place: place, heard: heard,
                        category: category, consumer: consumer, payment: payment, fix: fix, visitedPlace: visitedPlace)
        e.timeZoneID = timeZoneID
        e.createdAt = createdAt
        e.photo = photo
        e.photoThumb = photoThumb
        e.morePhotos = morePhotos
        e.keepsakeThumb = keepsakeThumb
        e.tags = tags
        e.itemsText = itemsText
        e.line = line
        e.notes = notes
        return e
    }
}

/// An expense being reviewed before it is saved.
struct Draft: Identifiable {
    let id = UUID()
    var expense: Expense?
    var title: String
    var amountText: String
    var currency: String
    var date: Date
    var heard: String
    var category: String = ""
    /// 1.49: the line inside the category ("" = none).
    var line: String = ""
    /// 1.60: copied from an old expense — the sheet fits the line to the list Steward has today.
    var fitsLine = false
    var consumer: String = Consumers.initial
    /// 1.36: "Cash" (a new expense) or "Card".
    var payment: String = Payment.initial.rawValue
    var visitedPlace: String = ""
    /// Where it was logged: for a new expense the fix when the check sheet opened.
    var fix: Fix?
    /// The town and country it was logged in ("Stockholm, Sweden"), shown under the map (1.8).
    var area: String = ""
    /// 1.8: the place the app filled in by itself, and how far away it was used before.
    var autoPlace: String = ""
    var autoPlaceMetres: Double?
    /// 1.56: the photos — receipts and keepsakes, several of each (1.13–1.55: one photo).
    var photos = PhotoSet()
    /// The first receipt photo: the one "Scan receipt" took.
    var receiptPhoto: Data? { photos.receipts.first?.photo }
    /// 1.35: when it was logged (now for a new one), and the phone's position then.
    var loggedAt: Date = Date()
    var loggedFix: Fix?
    /// 1.35: the position is the place's own (caption "Position of …").
    var fixFromPlace = false
    /// 1.35: the position was worked out again on the sheet (place or time changed).
    var settled = false
    /// 1.41: the tags as typed ("birthday, garden").
    var tagsText: String = ""
    /// 1.59: Notes as typed; a long one is cut, so iCloud always takes it.
    var notes: String = ""
    var storedNotes: String { String(notes.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2000)) }
    /// 1.42: what the receipt scan read, said under the photo when the sheet opens.
    var receiptNote: String? = nil
    /// 1.45: the receipt's items as stored (see `ReceiptItems`). UI tests can start with two (`-itemsSample`).
    var itemsText: String = ProcessInfo.processInfo.arguments.contains("-itemsSample") ? "Mjölk\t14.9\t\nBröd\t38.0\t" : ""

    /// 1.35 (his ask): a place with a position gives its own; entered later without one = none.
    mutating func settlePosition(visits: [Visit]) {
        let p = Places.position(place: visitedPlace, date: date, loggedAt: loggedAt, loggedFix: loggedFix, history: visits)
        fix = p.fix
        fixFromPlace = p.fromPlace
        settled = true
    }

    /// 1.35: entered more than 30 minutes after the time it happened.
    var isLater: Bool { Places.isLater(date: date, loggedAt: loggedAt) }

    var amount: Double? {
        let value = Double(amountText.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
        guard let value, value > 0 else { return nil }
        return (value * 100).rounded() / 100
    }

    static func format(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.2f", value)
    }
}

extension Draft {
    init(editing e: Expense) {
        self.init(expense: e, title: e.title, amountText: Draft.format(e.amount),
                  currency: e.currency, date: e.date, heard: e.heard, category: e.category, consumer: e.consumer,
                  payment: Payment(stored: e.payment).rawValue,
                  visitedPlace: e.visitedPlace, fix: e.fix, area: e.place, photos: e.photoSet,
                  loggedAt: e.createdAt, loggedFix: e.fix, tagsText: Tags.shown(e.tags), itemsText: e.itemsText)
        line = e.line
        notes = e.notes
    }
}

/// Who an expense was for. 1.43 (his ask): three fixed names — Martin (blue), AMS (yellow),
/// Anna (green). Nothing is kept in the settings any more, so nothing can drift between
/// devices. The value stored with an expense is the plain name.
enum Consumers {
    /// What 1.33–1.42 kept in the settings: only read once, to move old expenses onto the fixed names.
    static let legacyKey = "consumerNames"
    /// 1.34: in picture mode the three invented names, held in memory only (never stored).
    static var pictureNames: [String]?

    static var names: [String] { pictureNames ?? WhoNames.fixed }
    static var all: [String] { names }
    static var initial: String { names[0] }

    /// Moves expenses stored under the old list's names onto the fixed names. Runs once.
    @MainActor
    static func migrateIfNeeded(in context: ModelContext) {
        guard pictureNames == nil else { return }
        let old = WhoNames.decode(UserDefaults.standard.string(forKey: legacyKey) ?? "")
        guard let old else { return }
        let map = WhoNames.migration(oldNames: old)
        if !map.isEmpty {
            guard let all = try? context.fetch(FetchDescriptor<Expense>()) else { return }
            // One look-up per expense, so a swap stays right.
            for e in all { if let to = map[e.consumer] { e.consumer = to } }
            guard (try? context.save()) != nil else { return }
        }
        // Done once: the old list is forgotten, so a second run can never move a name twice.
        UserDefaults.standard.removeObject(forKey: legacyKey)
    }
}

/// 1.35 (his ask): one photo per place, kept by the place's name (lowercased, trimmed).
@Model
final class PlacePhoto {
    var key: String = ""
    @Attribute(.externalStorage) var photo: Data?
    var thumb: Data?

    init(key: String, photo: Data?, thumb: Data?) {
        self.key = key
        self.photo = photo
        self.thumb = thumb
    }

    static func key(_ name: String) -> String { name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
}

/// 1.56 (his picks): one count or one "Add cash" of a wallet, synced through iCloud like the expenses.
/// One wallet per currency (see `CashLedger`). Before 1.56 the last count was kept on this iPhone only.
@Model
final class CashEvent {
    /// "count" or "add".
    var kind: String = "count"
    var amount: Double = 0
    var currency: String = ""
    var date: Date = Date()
    /// For an add: where it came from ("Cash machine", "Hotel stash", …).
    var source: String = ""

    init(kind: CashMove.Kind, amount: Double, currency: String, date: Date = Date(), source: String = "") {
        self.kind = kind.rawValue
        self.amount = amount
        self.currency = currency
        self.date = date
        self.source = source
    }

    var move: CashMove {
        CashMove(kind: CashMove.Kind(rawValue: kind) ?? .count, amount: amount, currency: currency, date: date, source: source)
    }
}
