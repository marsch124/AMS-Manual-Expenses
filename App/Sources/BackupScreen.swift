import ExpenseCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// 1.38 (his yes): Settings › Backup. One file with every expense (photos too) that he keeps in
/// Files, best in iCloud Drive. Restoring adds only what the phone does not have; nothing already
/// there is changed or removed.
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

extension BackupExpense {
    init(_ e: Expense) {
        self.init(title: e.title, amount: e.amount, currency: e.currency, date: e.date, timeZoneID: e.timeZoneID,
                  place: e.place, heard: e.heard, createdAt: e.createdAt, category: e.category, consumer: e.consumer,
                  payment: e.payment, latitude: e.latitude, longitude: e.longitude, locationAccuracy: e.locationAccuracy,
                  visitedPlace: e.visitedPlace, photo: e.photo, photoThumb: e.photoThumb, tags: e.tags, items: e.itemsText, line: e.line,
                  morePhotos: e.morePhotos, keepsakeThumb: e.keepsakeThumb, notes: e.notes)
    }

    func made() -> Expense {
        let fix = latitude.flatMap { lat in longitude.map { Fix(latitude: lat, longitude: $0, accuracy: locationAccuracy) } }
        let e = Expense(title: title, amount: amount, currency: currency, date: date, place: place, heard: heard,
                        category: category, consumer: consumer, payment: payment, fix: fix, visitedPlace: visitedPlace)
        e.timeZoneID = timeZoneID
        e.createdAt = createdAt
        e.photo = photo
        e.photoThumb = photoThumb
        e.morePhotos = morePhotos
        e.keepsakeThumb = keepsakeThumb
        e.tags = tags ?? ""
        e.itemsText = items ?? ""
        e.line = line ?? ""
        e.notes = notes ?? ""
        return e
    }
}

struct BackupScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    /// 1.56: the wallet's counts and adds go into the backup too.
    @Query private var cashEvents: [CashEvent]
    /// When the last backup was saved (seconds since 1970; 0 = never).
    @AppStorage("lastBackup") private var lastBackup = 0.0
    @State private var document: BackupDocument?
    @State private var exporting = false
    @State private var importing = false
    @State private var message: String?

    private var age: (days: Int?, overdue: Bool) {
        Backup.age(of: lastBackup > 0 ? Date(timeIntervalSince1970: lastBackup) : nil, now: Date(), calendar: .current)
    }

    private var lastText: String {
        guard let days = age.days else { return "Never" }
        return days == 0 ? "Today" : (days == 1 ? "Yesterday" : "\(days) days ago")
    }

    private var fileName: String {
        "AMS Manual Expenses backup " + Date().formatted(.iso8601.year().month().day())
    }

    var body: some View {
        List {
            Group {
            // 1.39 (his yes): the backup in iCloud — expenses, photos and settings follow him to his devices.
            Section {
                HStack {
                    Label("Backup in iCloud", systemImage: "icloud")
                    Spacer()
                    Text(CloudSync.signedIn ? "On" : "Off")
                        .fontWeight(.semibold)
                        .foregroundStyle(CloudSync.signedIn ? Color.green : Color.orange)
                        .accessibilityIdentifier("backup-icloud")
                }
            } footer: {
                Text(CloudSync.signedIn
                     ? "Every expense, photo and setting is kept in your iCloud, and shows on your other iPhones and iPads signed in to the same iCloud. Nothing to do."
                     : "Sign in to iCloud in the iPhone’s Settings app to turn this on. Until then the expenses stay on this iPhone only.")
            }
            Section {
                HStack {
                    Text("Last backup")
                    Spacer()
                    Text(lastText)
                        .foregroundStyle(age.overdue ? Color.orange : Color.secondary)
                        .accessibilityIdentifier("backup-last")
                }
                Button {
                    let file = BackupFile(savedAt: Date(), expenses: expenses.map(BackupExpense.init),
                                          cashEvents: cashEvents.map { BackupCashEvent(kind: $0.kind, amount: $0.amount, currency: $0.currency, date: $0.date, source: $0.source) })
                    if let data = try? Backup.encode(file) {
                        document = BackupDocument(data: data)
                        exporting = true
                    }
                } label: {
                    Label("Back up now", systemImage: "icloud.and.arrow.up")
                        .fontWeight(.semibold)
                }
                .accessibilityIdentifier("backup-now")
            } header: {
                Text("An extra copy as a file")
            } footer: {
                Text("Saves every expense, with its photos, and the wallet as one file. In the list that opens, choose iCloud Drive. Orange means 14 days or more without a backup, or none yet.")
            }
            Section {
                Button {
                    importing = true
                } label: {
                    Label("Restore from a backup", systemImage: "icloud.and.arrow.down")
                }
                .accessibilityIdentifier("backup-restore")
            } footer: {
                Text("Adds the expenses that are in the file and not on this iPhone. Nothing here is changed or removed.")
            }
            if let message {
                Section {
                    Text(message).accessibilityIdentifier("backup-message")
                }
            }
            }
            .tightRows()
        }
        .tightList()
        .navigationTitle("Backup")
        .navigationBarTitleDisplayMode(.inline)
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: fileName) { result in
            switch result {
            case .success:
                lastBackup = Date().timeIntervalSince1970
                message = "Saved: \(expenses.count) expenses."
            case .failure:
                message = "The backup was not saved. Try again."
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            restore(result)
        }
    }

    private func restore(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { message = "The file could not be opened."; return }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        do {
            let file = try Backup.decode(try Data(contentsOf: url))
            let missing = Backup.missing(in: file, existingKeys: Set(expenses.map { BackupExpense($0).key }))
            for item in missing { context.insert(item.made()) }
            let have = Set(cashEvents.map { BackupCashEvent(kind: $0.kind, amount: $0.amount, currency: $0.currency, date: $0.date, source: $0.source).key })
            for c in Backup.missingCash(in: file, existingKeys: have) {
                guard let kind = CashMove.Kind(rawValue: c.kind) else { continue }
                context.insert(CashEvent(kind: kind, amount: c.amount, currency: c.currency, date: c.date, source: c.source))
            }
            try? context.save()
            let there = file.expenses.count - missing.count
            message = "Restored \(missing.count) expenses. \(there) were already here."
        } catch Backup.Failure.newerFormat {
            message = "This backup is from a newer version of the app. Update the app first."
        } catch {
            message = "That file is not a backup of this app."
        }
    }
}
