import ExpenseCore
import SwiftUI

/// Everything touched only now and then: the export, What's new, How it works and the
/// version — the same place AMS Packing keeps them.
struct SettingsScreen: View {
    @Environment(\.dismiss) private var dismiss
    let csv: String
    /// 1.19: the weekly budget in kronor; 0 = none.
    @AppStorage("weeklyBudget") private var weeklyBudget = 0.0
    @State private var budgetText = ""
    /// 1.53 (his ask): the dictation language lives here now, not in the main screen's header.
    @AppStorage("dictationLanguage") private var language = "en-US"
    @State private var choosingStewardFolder = false
    @State private var stewardFolderName = StewardFolder.name

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section("Your expenses") {
                    NavigationLink { CategoriesScreen() } label: { Text("Categories") }
                        .accessibilityIdentifier("settings-categories")
                    NavigationLink { PlacesScreen() } label: { Text("Places") }
                        .accessibilityIdentifier("settings-places")
                    NavigationLink { BackupScreen() } label: { Label("Backup", systemImage: "icloud.and.arrow.up") }
                        .accessibilityIdentifier("settings-backup")
                    ShareLink(item: CSVExport(csv: csv), preview: SharePreview("AMS Manual Expenses.csv")) {
                        Label("Export all as CSV", systemImage: "square.and.arrow.up")
                    }
                    .accessibilityIdentifier("settings-export")
                    Button { choosingStewardFolder = true } label: {
                        HStack {
                            Label("Steward handover folder", systemImage: "folder").foregroundStyle(.primary)
                            Spacer()
                            Text(stewardFolderName ?? "Not chosen").foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("settings-steward-folder")
                }
                Section {
                    Picker("Dictation language", selection: $language) {
                        Text("English").tag("en-US")
                        Text("Svenska").tag("sv-SE")
                        Text("Deutsch").tag("de-DE")
                    }
                    .accessibilityIdentifier("settings-language")
                } footer: {
                    Text("The language you speak to the microphone on the main screen.")
                }
                Section {
                    HStack {
                        Text("Weekly budget")
                        TextField("None", text: $budgetText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("settings-budget")
                            .onChange(of: budgetText) { _, text in weeklyBudget = Budget.parse(text) }
                        Text("kr").foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("In kronor. The “This week” card on the main screen then says how much is left. Leave it empty for no budget.")
                }
                .onAppear { budgetText = weeklyBudget > 0 ? Draft.format(weeklyBudget) : "" }
                Section("About") {
                    NavigationLink { WhatsNewScreen() } label: { Text("What's new") }
                        .accessibilityIdentifier("settings-whatsnew")
                    NavigationLink { GuideScreen() } label: { Text("How it works") }
                        .accessibilityIdentifier("settings-howitworks")
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(AppVersion.text)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("settings-version")
                    }
                }
                }
                .tightRows()
            }
            .tightList()
            .fileImporter(isPresented: $choosingStewardFolder, allowedContentTypes: [.folder]) { result in
                if case .success(let url) = result { StewardFolder.save(url); stewardFolderName = StewardFolder.name }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("settings-done")
                }
            }
        }
    }
}

/// "1.0 (3)": the version and the TestFlight build, read from the app itself.
enum AppVersion {
    static var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?" }
    static var build: String { Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?" }
    static var text: String { "\(version) (\(build))" }
}

struct WhatsNewScreen: View {
    var body: some View {
        List {
            Group {
            ForEach(Array(Releases.all.enumerated()), id: \.element.version) { index, release in
                Section {
                    ForEach(release.lines, id: \.self) { Text($0) }
                } header: {
                    HStack {
                        Text(release.version)
                            .accessibilityIdentifier("whatsnew-\(index)-version")
                        Spacer()
                        Text(release.date)
                    }
                }
            }
            }
            .tightRows()
        }
        .tightList()
        .navigationTitle("What's new")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct GuideScreen: View {
    /// 1.35: the picture guide (`GuidePage` in GuideViews.swift).
    var body: some View { GuidePage() }
}
