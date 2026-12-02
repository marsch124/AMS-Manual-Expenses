import Foundation

/// 1.39: his settings (category list, names, icons, budget …) follow him to his other devices
/// through iCloud's small key-value store. The newest stamp wins as a whole.
public enum SettingsMerge {
    public enum Action: Equatable, Sendable {
        /// Take iCloud's settings (they are newer than this device's last sync).
        case pull
        /// Send this device's settings (they differ from what iCloud has).
        case push
        case nothing
    }

    /// `cloud` is nil when iCloud has nothing yet. Values are compared as plain text.
    public static func decide(localStamp: Double, cloudStamp: Double,
                              local: [String: String], cloud: [String: String]?) -> Action {
        guard let cloud, cloudStamp > 0 else { return local.isEmpty ? .nothing : .push }
        if cloudStamp > localStamp { return cloud == local ? .nothing : .pull }
        return cloud == local ? .nothing : .push
    }
}
