import ExpenseCore
import SwiftUI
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

    /// Writes the file atomically into the chosen folder.
    static func write(_ data: Data, fileName: String) throws {
        guard let folder = resolve() else { throw CocoaError(.fileNoSuchFile) }
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        try data.write(to: folder.appendingPathComponent(fileName), options: .atomic)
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
        HandoverExpense(createdAt: createdAt, heard: heard, date: date, title: title, amount: amount,
                        currency: currency, category: category, who: consumer, note: "",
                        tags: Tags.parse(tags), hasPhoto: photoThumb != nil || keepsakeThumb != nil || photo != nil || morePhotos != nil, sek: sek, paidByCard: paidBy == .card, line: line)
    }
}
