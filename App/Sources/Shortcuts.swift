import AppIntents
import SwiftUI
import UIKit

/// 1.5 (his ask): "Dictate expense" for the Shortcuts app and the Action button — opens the
/// app and starts listening at once.
struct DictateExpenseIntent: AppIntent {
    static var title: LocalizedStringResource = "Dictate expense"
    static var description = IntentDescription("Opens AMS Manual Expenses and starts listening straight away.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        DictationRequest.shared.pending = true
        return .result()
    }
}

/// Puts the action in Shortcuts and in Settings › Action Button › Shortcut by itself.
struct ExpenseShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: DictateExpenseIntent(),
                    phrases: ["Dictate an expense in \(.applicationName)",
                              "Log an expense in \(.applicationName)"],
                    shortTitle: "Dictate expense",
                    systemImageName: "mic.fill")
    }
}

/// The bridge from the action to the screen: set by the action, taken by the main screen
/// as soon as it is on show (also when the app was not running yet).
@MainActor
final class DictationRequest: ObservableObject {
    static let shared = DictationRequest()
    @Published var pending = false
}

/// 1.35 (his ask, 29 Nov 2026): the Home Screen actions — a long press on the app icon.
/// Three fixed ones (Info.plist: dictate, type, map) and one that follows the latest expense
/// ("Same again", set by the app whenever it leaves the screen).
@MainActor
final class QuickActions: ObservableObject {
    enum Kind: String { case dictate, type, map, sameAgain = "same-again" }

    static let shared = QuickActions()
    @Published var pending: Kind?

    func take(_ item: UIApplicationShortcutItem) {
        pending = Kind(rawValue: item.type)
    }

    /// "Same again" with the latest expense's description underneath; none without an expense.
    static func update(latest title: String?) {
        guard !ExpensesApp.isolated else { return }
        guard let title, !title.isEmpty else {
            UIApplication.shared.shortcutItems = []
            return
        }
        UIApplication.shared.shortcutItems = [
            UIApplicationShortcutItem(type: Kind.sameAgain.rawValue, localizedTitle: "Same again",
                                      localizedSubtitle: title,
                                      icon: UIApplicationShortcutIcon(systemImageName: "arrow.clockwise"))
        ]
    }
}

/// Hands the chosen Home Screen action to `QuickActions`, at a cold start and while running.
final class QuickActionDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        if let item = options.shortcutItem {
            Task { @MainActor in QuickActions.shared.take(item) }
        }
        let config = UISceneConfiguration(name: nil, sessionRole: session.role)
        config.delegateClass = QuickActionSceneDelegate.self
        return config
    }
}

final class QuickActionSceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(_ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem,
                     completionHandler: @escaping (Bool) -> Void) {
        Task { @MainActor in QuickActions.shared.take(shortcutItem) }
        completionHandler(true)
    }
}
