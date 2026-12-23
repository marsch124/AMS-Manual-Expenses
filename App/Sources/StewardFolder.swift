import ExpenseCore
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 1.46 (draft): the folder in iCloud Drive where "Send to Steward" puts its file.
/// Chosen once; kept as a bookmark on this iPhone only (not synced).
enum StewardFolder {
    static let key = "stewardFolderBookmark"

    static func save(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if let data = try? url.bookmarkData() { UserDefaults.standard.set(data, forKey: key) }
    }

    static func resolve() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, bookmarkDataIsStale: &stale) else { return nil }
        if stale { save(url) }
        return url
    }

    static var name: String? { resolve()?.lastPathComponent }

    /// Writes the file atomically, coordinated with iCloud. The caller holds the folder's access.
    static func write(_ data: Data, to file: URL) throws {
        var failure: Error?
        var error: NSError?
        NSFileCoordinator().coordinate(writingItemAt: file, options: .forReplacing, error: &error) { url in
            do { try data.write(to: url, options: .atomic) } catch { failure = error }
        }
        if let problem = error ?? failure { throw problem }
    }

    /// 1.57: one entry's photos into the month's photos folder. Gives back the ones that are there
    /// (a file of the same name and size is left as it is) and whether any could not be written.
    static func writePhotos(first: Data?, more: Data?, missing: Bool, id: String,
                            into folder: URL) -> (sent: [HandoverPhoto], incomplete: Bool) {
        let set = PhotoSet(first: first, firstThumb: nil, more: more)
        let wanted = StewardHandover.photos(of: set, id: id)
        // A photos field that cannot be read, or a small picture whose photo is not here yet: said, not hidden.
        var incomplete = set.unreadable != nil || missing || wanted.isEmpty
        guard !wanted.isEmpty else { return ([], incomplete) }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var sent: [HandoverPhoto] = []
        for photo in wanted {
            let file = folder.appendingPathComponent(photo.entry.file)
            let size = (try? FileManager.default.attributesOfItem(atPath: file.path))?[.size] as? Int
            do {
                // The name holds the picture's own fingerprint: one that iCloud took off the iPhone is still the same one.
                let away = FileManager.default.fileExists(atPath: folder.appendingPathComponent(".\(photo.entry.file).icloud").path)
                if size != photo.data.count, !away { try write(photo.data, to: file) }
                sent.append(photo.entry)
            } catch {
                incomplete = true
            }
        }
        return (sent, incomplete)
    }

    /// 1.57: after a good send, the month's photos that the new file no longer names are removed.
    /// Only files with our own names; anything else in the folder stays.
    static func clean(_ folder: URL, keeping: Set<String>, of doubtful: Set<String>) {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        for name in StewardHandover.stalePhotos(inFolder: names, keeping: keeping) where !doubtful.contains(where: { name.hasPrefix($0 + "-") }) {
            var error: NSError?
            NSFileCoordinator().coordinate(writingItemAt: folder.appendingPathComponent(name),
                                           options: .forDeleting, error: &error) { url in
                try? FileManager.default.removeItem(at: url)
            }
        }
    }
}

/// 1.57: "Send to Steward". One send at a time, also when the page is left and opened again.
@MainActor
final class StewardSender: ObservableObject {
    static let shared = StewardSender()
    @Published private(set) var sending = false
    /// What happened, and the month (its key) it happened to.
    @Published var result: (month: String, line: String)?

    private var background = UIBackgroundTaskIdentifier.invalid
    private func endBackground() {
        guard background != .invalid else { return }
        UIApplication.shared.endBackgroundTask(background)
        background = .invalid
    }

    /// The photos go first, the file last, so the file never names a photo that is not on its way.
    /// Photos are taken from the store one expense at a time; the file work is off the main thread.
    func send(year: Int, month: Int, monthName: String, expenses: [Expense], sek: (Expense) -> Double?) {
        guard !sending, let folder = StewardFolder.resolve() else { return }
        let going = expenses.map { ($0, $0.handover(sek: sek($0))) }
            .filter { StewardHandover.goes($0.1, year: year, month: month) }
        let key = StewardHandover.monthKey(year: year, month: month)
        let photosFolder = folder.appendingPathComponent(StewardHandover.photosFolderName(year: year, month: month),
                                                         isDirectory: true)
        let file = folder.appendingPathComponent(StewardHandover.fileName(year: year, month: month))
        sending = true
        result = nil
        // A little more time if the app is put away while sending.
        // When that time is up the send goes on once the app is opened again; without this iOS would close the app.
        background = UIApplication.shared.beginBackgroundTask { [weak self] in MainActor.assumeIsolated { self?.endBackground() } }
        Task {
            let scoped = folder.startAccessingSecurityScopedResource()
            defer {
                if scoped { folder.stopAccessingSecurityScopedResource() }
                sending = false
                endBackground()
            }
            var items: [HandoverExpense] = []
            var incomplete = 0
            var doubtful: Set<String> = []   // entries with a picture this iPhone could not read now
            for (expense, value) in going {
                var item = value
                // Removed while we were sending: it does not go.
                guard !expense.isDeleted, expense.modelContext != nil else { continue }
                if item.hasPhoto {
                    let first = expense.photo, more = expense.morePhotos, id = StewardHandover.stableID(item)
                    // The small pictures are here but a big one is not (still on its way from iCloud).
                    let missing = (expense.photoThumb != nil && first == nil) || (expense.keepsakeThumb != nil && more == nil)
                    let written = await Task.detached(priority: .userInitiated) {
                        StewardFolder.writePhotos(first: first, more: more, missing: missing, id: id, into: photosFolder)
                    }.value
                    item.photos = written.sent
                    if written.incomplete { incomplete += 1; doubtful.insert(id) }
                }
                items.append(item)
            }
            let built = StewardHandover.build(year: year, month: month, expenses: items, sentAt: Date())
            let named = items.flatMap(\.photos)
            // The pictures of an entry that did not go whole stay where they are: only what is surely old is removed.
            let keepAll = doubtful
            let problem: String? = await Task.detached(priority: .userInitiated) {
                do {
                    try StewardFolder.write(built.data, to: file)
                } catch let e as NSError {
                    return e.domain == NSCocoaErrorDomain && e.code == NSFileWriteOutOfSpaceError
                        ? "Could not send: the iPhone is full. Make some room and send again."
                        : "Could not send. Try again; if it stays so, choose the folder again in Settings."
                }
                StewardFolder.clean(photosFolder, keeping: Set(named.map(\.file)), of: keepAll)
                return nil
            }.value
            let line = problem
                ?? StewardHandover.sentLine(entries: built.count, cards: built.cards, receipts: named.filter { $0.kind == .receipt }.count,
                                           keepsakes: named.filter { $0.kind == .keepsake }.count,
                                           incomplete: incomplete, month: monthName)
            result = (key, line)
        }
    }
}

/// 1.48: Steward's category list, read from "Steward categories.json" in the same folder.
/// No folder, no file or a file that is not right: nil, and nothing is shown anywhere.
enum StewardList {
    /// Applied once on this iPhone: the list was taken over from Steward (it only tells the first
    /// offer, a big card, from a later change, a quiet line). Not synced.
    static let appliedKey = "stewardCategoriesApplied"

    static func read() -> [String]? {
        // UI tests: `-stewardCategoriesSample "Fika|Gifts"` stands in for the file.
        if ExpensesApp.uiTesting, let sample = UserDefaults.standard.string(forKey: "stewardCategoriesSample") {
            let names = sample.split(separator: "|").map(String.init)
            return names.isEmpty ? nil : names
        }
        guard let folder = StewardFolder.resolve() else { return nil }
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        let file = folder.appendingPathComponent(StewardCategories.fileName)
        // A file still in iCloud only: ask for it; it is read the next time the page opens.
        try? FileManager.default.startDownloadingUbiquitousItem(at: file)
        var data: Data?
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: file, options: [], error: &error) { url in
            data = try? Data(contentsOf: url)
        }
        guard let data else { return nil }
        return StewardCategories.parse(data)
    }

    /// 1.49: the lines of each category from the same file; [:] = no file, or an older file without lines.
    static func readLines() -> [String: [String]] {
        // UI tests: `-stewardLinesSample "Fika=Cafés,Bakery;Gifts=Birthday"` stands in for the file.
        if ExpensesApp.uiTesting, let sample = UserDefaults.standard.string(forKey: "stewardLinesSample") {
            var out: [String: [String]] = [:]
            for part in sample.split(separator: ";") {
                let kv = part.split(separator: "=", maxSplits: 1).map(String.init)
                if kv.count == 2 { out[kv[0]] = kv[1].split(separator: ",").map(String.init) }
            }
            return out
        }
        guard let folder = StewardFolder.resolve() else { return [:] }
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        let file = folder.appendingPathComponent(StewardCategories.fileName)
        // 1.50: a file still in iCloud only is asked for here too (before, only `read()` asked).
        try? FileManager.default.startDownloadingUbiquitousItem(at: file)
        var data: Data?
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: file, options: [], error: &error) { url in
            data = try? Data(contentsOf: url)
        }
        return data.map(StewardCategories.parseLines) ?? [:]
    }

    /// Steward's list when it is there and the app's own list is not the same.
    static func changed(app: [String]) -> [String]? {
        guard let list = read(), StewardCategories.differs(current: app, steward: list) else { return nil }
        return list
    }
}

extension Expense {
    /// The expense as the handover file needs it.
    func handover(sek: Double?) -> HandoverExpense {
        var out = HandoverExpense(createdAt: createdAt, heard: heard, date: date, title: title, amount: amount,
                        currency: currency, category: category, who: consumer, note: notes,
                        tags: Tags.parse(tags), hasPhoto: photoThumb != nil || keepsakeThumb != nil || photo != nil || morePhotos != nil, sek: sek, paidByCard: paidBy == .card, line: line)
        out.shop = visitedPlace   // 1.58
        return out
    }
}
