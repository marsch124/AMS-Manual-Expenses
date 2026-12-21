import ExpenseCore
import Foundation
import SwiftData

/// 1.39 (his yes): the backup in iCloud. Expenses and place photos sync through CloudKit
/// (his private iCloud database); his settings through iCloud's key-value store.
enum CloudSync {
    static let containerID = "iCloud.com.schabbauer.AMSManualExpenses"

    /// True when this iPhone is signed in to iCloud.
    static var signedIn: Bool { FileManager.default.ubiquityIdentityToken != nil }

    /// The store: in iCloud when it can be, else on the iPhone only (the same file, so nothing is lost
    /// and iCloud picks it up when it works again). Tests and picture mode: memory only.
    static func makeContainer(isolated: Bool) -> ModelContainer? {
        let schema = Schema([Expense.self, PlacePhoto.self, CashEvent.self])
        if isolated {
            return try? ModelContainer(for: schema,
                                       configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        }
        if let cloud = try? ModelContainer(for: schema,
                                           configurations: ModelConfiguration(schema: schema, cloudKitDatabase: .private(containerID))) {
            return cloud
        }
        return try? ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, cloudKitDatabase: .none))
    }
}

/// His settings in iCloud's key-value store: one dictionary of texts and a time stamp.
@MainActor
final class SettingsSync {
    static let shared = SettingsSync()
    private let keys = [CategoryList.key, CategoryList.defaultKey, Looks.iconsKey,
                        "weeklyBudget", "placesNearestFirst", "cashLowLevels"]
    private let cloudKey = "settings.v1", cloudStampKey = "settings.stamp", localStampKey = "settingsStamp"
    private var pending: Task<Void, Never>?
    private var started = false

    /// Take over iCloud's newer settings, send ours, then keep both in step.
    func start() {
        guard !started else { return }
        started = true
        syncNow()
        NotificationCenter.default.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.syncNow() }
        }
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.later() }
        }
        NSUbiquitousKeyValueStore.default.synchronize()
    }

    private func later() {
        pending?.cancel()
        pending = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if !Task.isCancelled { self?.syncNow() }
        }
    }

    private func local() -> [String: String] {
        var out: [String: String] = [:]
        for key in keys {
            if let value = UserDefaults.standard.object(forKey: key) { out[key] = "\(value)" }
        }
        return out
    }

    private func syncNow() {
        let store = NSUbiquitousKeyValueStore.default
        let defaults = UserDefaults.standard
        let cloud = (store.dictionary(forKey: cloudKey) as? [String: String])
        let cloudStamp = store.double(forKey: cloudStampKey)
        let localStamp = defaults.double(forKey: localStampKey)
        switch SettingsMerge.decide(localStamp: localStamp, cloudStamp: cloudStamp, local: local(), cloud: cloud) {
        case .pull:
            for key in keys {
                guard let text = cloud?[key] else { continue }
                if key == "weeklyBudget" { defaults.set(Double(text) ?? 0, forKey: key) }
                else if key == "placesNearestFirst" { defaults.set(text == "true" || text == "1", forKey: key) }
                else { defaults.set(text, forKey: key) }
            }
            defaults.set(cloudStamp, forKey: localStampKey)
        case .push:
            let now = Date().timeIntervalSince1970
            store.set(local(), forKey: cloudKey)
            store.set(now, forKey: cloudStampKey)
            defaults.set(now, forKey: localStampKey)
            store.synchronize()
        case .nothing:
            break
        }
    }
}
