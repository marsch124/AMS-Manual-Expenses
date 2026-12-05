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

extension Expense {
    /// The expense as the handover file needs it.
    func handover(sek: Double?) -> HandoverExpense {
        HandoverExpense(createdAt: createdAt, heard: heard, date: date, title: title, amount: amount,
                        currency: currency, category: category, who: consumer, note: "",
                        tags: Tags.parse(tags), hasPhoto: photo != nil || photoThumb != nil, sek: sek, paidByCard: paidBy == .card)
    }
}
