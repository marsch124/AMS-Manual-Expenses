import ExpenseCore
import SwiftData
import SwiftUI

@main
struct ExpensesApp: App {
    /// UI tests start the app with `-uiTesting`: an empty store kept in memory only, and no
    /// location question (its system alert would sit on top of every test).
    static let uiTesting = ProcessInfo.processInfo.arguments.contains("-uiTesting")
    /// 1.34: picture mode (`-pictures`, `-show <screen>`): made-up expenses for screenshots.
    static let picture = PictureMode.parse(ProcessInfo.processInfo.arguments)
    /// The app touches nothing outside itself: no location question, no internet, no stored
    /// settings changed. True in UI tests and in picture mode.
    static let isolated = uiTesting || picture.sample

    @UIApplicationDelegateAdaptor(QuickActionDelegate.self) private var appDelegate
    @StateObject private var rates = ExchangeRates()
    private let container: ModelContainer?

    init() {
        // The category list lives in UserDefaults, which a UI test run does not wipe:
        // every test starts from the list a new install has.
        if Self.uiTesting {
            UserDefaults.standard.removeObject(forKey: CategoryList.key)
            UserDefaults.standard.removeObject(forKey: CategoryList.defaultKey)
            UserDefaults.standard.removeObject(forKey: Looks.iconsKey)
            UserDefaults.standard.removeObject(forKey: Consumers.legacyKey)
            UserDefaults.standard.removeObject(forKey: "lastBackup")
        }
        // 1.33: the "who was it for" names are filled once from the stored expenses, before any
        // screen shows (a screen's own query may not have loaded yet and would see no expenses).
        // 1.39: the store lives in his iCloud (CloudKit) when the iPhone is signed in; his settings follow too.
        if !Self.isolated { SettingsSync.shared.start() }
        let made = CloudSync.makeContainer(isolated: Self.isolated)
        container = made
        if Self.picture.sample {
            // Picture mode: invented names held in memory, sample expenses in the memory store.
            // Nothing is written to the settings or to a file.
            Consumers.pictureNames = PictureSample.names
            if let made { PictureSample.fill(ModelContext(made)) }
        } else if let made {
            Consumers.migrateIfNeeded(in: ModelContext(made))
        }
        // UI tests only: two expenses carrying an old name, for the "Not assigned" screen.
        if Self.uiTesting, ProcessInfo.processInfo.arguments.contains("-greySample"), let made {
            let c = ModelContext(made)
            for t in ["Old one", "Old two"] {
                c.insert(Expense(title: t, amount: 10, currency: "SEK", date: Date(), place: "", heard: "", consumer: "Work"))
            }
            try? c.save()
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(rates)
                // 1.63: every word and mark that takes the app's colour takes the same main colour.
                .tint(Looks.main)
        }
        .modelContainer(container ?? (try! ModelContainer(for: Expense.self, PlacePhoto.self, CashEvent.self,
                                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))))
    }
}
