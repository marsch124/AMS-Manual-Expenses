import ExpenseCore
import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @StateObject private var speech = SpeechRecognizer()
    @StateObject private var location = LocationService()
    @EnvironmentObject private var rates: ExchangeRates
    /// Empty means automatic (from location).
    @AppStorage("manualCurrency") private var manualCurrency = ""
    @AppStorage("dictationLanguage") private var language = "en-US"
    /// 1.53: the last cash count (on this iPhone only); -1 = never counted.
    @AppStorage("cashTotal") private var cashTotal = -1.0
    @AppStorage("cashCurrency") private var cashCurrency = ""
    /// 1.54: when the last count was saved (seconds since 1970; 0 = never).
    @AppStorage("cashCountedAt") private var cashCountedAt = 0.0
    /// 1.55: true when the wallet's start was a Cash out, not a photo count (for the hold menu's words).
    @AppStorage("cashFromCashOut") private var cashFromCashOut = false
    @State private var showCashCamera = false
    @State private var showCashLibrary = false
    @State private var cashItem: PhotosPickerItem?
    @State private var cashImage: CashImage?
    @State private var cashShot: UIImage?
    @State private var showCashOut = false
    @State private var cashTrouble = false
    /// 1.56 (his picks): wallets per currency, kept as counts and adds (synced); the wallet page;
    /// the currency the next count is for; what a count found missing.
    @Query(sort: \CashEvent.date, order: .reverse) private var cashEvents: [CashEvent]
    @AppStorage("cashLowLevels") private var cashLowLevels = ""
    @State private var showWallet = false
    @State private var countCurrency = ""
    @State private var missingCash: MissingCash?
    @AppStorage(CategoryList.defaultKey) private var defaultCategory = CategoryList.initialDefault
    @State private var typed = ""
    @State private var draft: Draft?
    @State private var showSettings = false
    @ObservedObject private var dictationRequest = DictationRequest.shared
    @ObservedObject private var quickAction = QuickActions.shared
    @FocusState private var typingFocused: Bool
    /// 1.62: the open check page came from the typing field while the keyboard was up, and is not saved yet.
    @State private var keyboardBackOnCancel = false
    /// UI tests cannot use the microphone: there a request is only counted (`home-dictate` value).
    @State private var testRequests = 0
    /// 1.9: counts saves, for the little vibration and the "Saved" check mark.
    @State private var saves = 0
    @State private var showSaved = false
    /// 1.42 (his ask): "Scan receipt" on the main screen — camera (or the photo library where there is no
    /// camera), the receipt is read, the check sheet opens filled in.
    @State private var showScanCamera = false
    @State private var showScanLibrary = false
    @State private var scanItem: PhotosPickerItem?
    @State private var scanning = false
    /// 1.25: which small card is open below (one at a time); all closed when the app starts.
    @State private var openTile: DayTile.Kind? = DayTile.Kind(pictureScreen: ExpensesApp.picture.screen)
    /// 1.34: picture mode (`-show map` / `-show statistics`) opens those screens at the start.
    @State private var pictureMap = false
    @State private var pictureStats = false
    /// 1.19: the expense just deleted, for the Undo bar.
    @State private var deleted: DeletedExpense?
    /// 1.19: the weekly budget in kronor from Settings; 0 = none.
    @AppStorage("weeklyBudget") private var weeklyBudget = 0.0

    private var autoCurrency: String {
        if ExpensesApp.picture.sample { return "SEK" }
        return location.currency ?? CurrencyDefaults.currency(forTimeZone: TimeZone.current.identifier) ?? "SEK"
    }
    private var defaultCurrency: String { manualCurrency.isEmpty ? autoCurrency : manualCurrency }
    private var currencyOptions: [String] {
        ["SEK", "EUR"].contains(autoCurrency) ? ["SEK", "EUR"] : ["SEK", "EUR", autoCurrency]
    }
    private var todays: [Expense] { expenses.filter { Calendar.current.isDateInToday($0.date) } }
    /// 1.12: yesterday's expenses, newest first, for the folded Yesterday section.
    private var yesterdays: [Expense] { expenses.filter { Calendar.current.isDateInYesterday($0.date) } }
    /// 1.19: "· SEK 766 left", or "· SEK 120 over" in orange; nothing without a budget.
    private var budgetNote: Text {
        let spent: Double = Statistics.total(thisWeeks.map(\.spend), rates: rates.table, calendar: .current).kronor
        guard let left = Budget.left(budget: weeklyBudget, spent: spent) else { return Text("") }
        return left >= 0 ? Text(" · \(Money.kronor(left)) left")
                         : Text(" · \(Money.kronor(-left)) over").foregroundColor(.orange)
    }

    /// 1.19: up to three descriptions logged at least three times — each one's latest expense.
    private var favourites: [Expense] {
        Statistics.favourites(expenses.map(\.spend), limit: 3, rates: rates.table, calendar: .current)
            .filter { $0.count >= 3 }
            .compactMap { f in
                expenses.filter { $0.title.trimmingCharacters(in: .whitespaces).lowercased() == f.title.lowercased() }
                    .max { $0.date < $1.date }
            }
    }

    /// 1.19: delete, and keep what it was for the Undo bar (6 s).
    private func remove(_ e: Expense) {
        let gone = DeletedExpense(e)
        context.delete(e)
        withAnimation { deleted = gone }
        Task {
            try? await Task.sleep(for: .seconds(ExpensesApp.uiTesting ? 20 : 6))
            if deleted?.id == gone.id { withAnimation { deleted = nil } }
        }
    }

    /// 1.18: this week's expenses, Monday to now.
    private var thisWeeks: [Expense] {
        let week = Statistics.range(.thisWeek, now: Date(), calendar: .current).interval
        return expenses.filter { $0.date >= week.start && $0.date < week.end }
    }
    /// 1.16: last week's expenses (Monday to Sunday before this week).
    private var lastWeeks: [Expense] {
        let week = Statistics.range(.lastWeek, now: Date(), calendar: .current).interval
        return expenses.filter { $0.date >= week.start && $0.date < week.end }
    }
    private var lastWeekTotal: String {
        Money.text(Statistics.total(lastWeeks.map(\.spend), rates: rates.table, calendar: .current), whole: true)
    }

    var body: some View {
        NavigationStack {
            List {
                Group {
                Section { header }
                Section {
                    dictation
                    // 1.19 (his pick): the descriptions logged most often, one tap each.
                    if !favourites.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(Array(favourites.enumerated()), id: \.element.id) { index, e in
                                Button(e.title) { sameAgain(e) }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                    .lineLimit(1)
                                    .accessibilityIdentifier("favourite-\(index)")
                            }
                            Spacer(minLength: 0)
                        }
                        .listRowInsets(EdgeInsets(top: 2, leading: 14, bottom: 6, trailing: 14))
                        .listRowSeparator(.hidden)
                    }
                }
                Section {
                    if todays.isEmpty {
                        Text("No expenses yet today.").foregroundStyle(.secondary)
                            .accessibilityIdentifier("today-empty")
                            .listRowBackground(FramedRow(top: true, bottom: true))
                    } else {
                        // 1.9: the Today card — today's total, big, and how many;
                        // 1.10 (his pick B): this week's days as small bars on the right.
                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(todayTotal)
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .minimumScaleFactor(0.6)
                                    .lineLimit(1)
                                    .accessibilityIdentifier("today-total")
                                Text(todays.count == 1 ? "1 expense" : "\(todays.count) expenses")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .accessibilityIdentifier("today-count")
                            }
                            Spacer(minLength: 12)
                            WeekBars(days: weekDays)
                        }
                        // 1.11 (his ask): tight — no extra space, and no "This week" line under the card.
                        .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
                        .listRowBackground(FramedRow(top: true, bottom: todays.isEmpty))
                    }
                    ForEach(Array(todays.enumerated()), id: \.element.id) { index, expense in
                        Button { draft = Draft(editing: expense) } label: { ExpenseRow(expense: expense) }
                            .tint(.primary)
                            // 1.11 (his ask): slimmer rows.
                            .listRowInsets(EdgeInsets(top: 3, leading: 14, bottom: 3, trailing: 14))
                            .accessibilityIdentifier("expense-row-\(index)")
                            .listRowBackground(FramedRow(top: false, bottom: index == todays.count - 1))
                            // 1.9: swipe to the right = log the same one again now.
                            .swipeActions(edge: .leading) {
                                Button { sameAgain(expense) } label: {
                                    Label("Same again", systemImage: "arrow.clockwise")
                                }
                                .tint(Looks.main)
                                .accessibilityIdentifier("row-same-again")
                            }
                            // A row with its own swipe actions loses the automatic Delete: so it is here too.
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) { remove(expense) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                    .onDelete { offsets in
                        let items = offsets.map { todays[$0] }
                        for item in items { remove(item) }
                    }
                } header: {
                    Text("Today")
                }
                // 1.25 (his pick 2 of 3, and "keep them under today's expenses"): three small cards on
                // one line — Yesterday, This week, Last week. A tap opens that one's expenses below it,
                // one at a time; a second tap closes. (1.12–1.24: three quiet fold-open lines.)
                Section {
                    HStack(spacing: 8) {
                        DayTile(kind: .yesterday, total: Money.text(Statistics.total(yesterdays.map(\.spend), rates: rates.table, calendar: .current), whole: true),
                                count: yesterdays.count, days: nil, isOpen: openTile == .yesterday) { toggle(.yesterday) }
                        DayTile(kind: .thisWeek, total: Money.text(Statistics.total(thisWeeks.map(\.spend), rates: rates.table, calendar: .current), whole: true),
                                count: thisWeeks.count, days: weekDays, isOpen: openTile == .thisWeek) { toggle(.thisWeek) }
                        DayTile(kind: .lastWeek, total: lastWeekTotal, count: lastWeeks.count,
                                days: weekDays(containing: Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()),
                                isOpen: openTile == .lastWeek) { toggle(.lastWeek) }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 2, leading: 0, bottom: 2, trailing: 0))
                }
                // 1.38 (his yes): this month so far against the same days of last month.
                let monthCompare = Statistics.monthCompare(expenses.map(\.spend), now: Date(), rates: rates.table, calendar: .current)
                if monthCompare.percent != nil {
                    Section {
                        MonthCard(compare: monthCompare)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 2, leading: 0, bottom: 2, trailing: 0))
                    }
                }
                if let open = openTile {
                    Section {
                        if open != .yesterday {
                            let items = open == .thisWeek ? thisWeeks : lastWeeks
                            // 1.24: the swatch explains the tinted top five; 1.19: the budget on this week.
                            HStack(spacing: 6) {
                                (Text(items.count == 1 ? "1 expense" : "\(items.count) expenses") + (open == .thisWeek ? budgetNote : Text("")))
                                    .accessibilityIdentifier("\(open.id)-count")
                                Spacer(minLength: 4)
                                if items.count > 5 { TopFiveNote(name: open.id) }
                            }
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
                        }
                        let rows = open == .yesterday ? yesterdays : (open == .thisWeek ? thisWeeks : lastWeeks).sorted { $0.date > $1.date }
                        // 1.23 (his ask): a week's five highest get a light green row.
                        let top = open == .yesterday ? Set<Int>() : Statistics.highest(rows.map(\.spend), rates: rates.table, calendar: .current)
                        ForEach(Array(rows.enumerated()), id: \.element.id) { index, expense in
                            Button { draft = Draft(editing: expense) } label: {
                                // 1.20/1.21: the week lists show whole amounts and the weekday.
                                ExpenseRow(expense: expense, wholeAmount: open != .yesterday, showsWeekday: open != .yesterday)
                            }
                                .tint(.primary)
                                .listRowInsets(EdgeInsets(top: 3, leading: 14, bottom: 3, trailing: 14))
                                .topFiveTint(top.contains(index))
                                .accessibilityIdentifier("\(open.id)-row-\(index)")
                                // 1.19 (his pick): Same again on older rows too.
                                .swipeActions(edge: .leading) {
                                    Button { sameAgain(expense) } label: {
                                        Label("Same again", systemImage: "arrow.clockwise")
                                    }
                                    .tint(Looks.main)
                                }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) { remove(expense) } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                }
                }
                .tightRows()
            }
            .tightList()
            // 1.11 (his ask): less space between the parts of the screen and between rows.
            // 1.53 (his ask): no app name in the header; the language moved to Settings.
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                // 1.53 (his ask): Map, Statistics and Settings at the bottom, centred, each with its word.
                ToolbarItemGroup(placement: .bottomBar) {
                    Spacer()
                    NavigationLink { TodayMapScreen(all: expenses) } label: {
                        BottomButton(word: "Map", symbol: "map")
                    }
                    .accessibilityLabel("Map")
                    .accessibilityIdentifier("home-map")
                    NavigationLink { StatisticsScreen() } label: {
                        BottomButton(word: "Statistics", symbol: "chart.bar")
                    }
                    .accessibilityLabel("Statistics")
                    .accessibilityIdentifier("home-statistics")
                    Button { showSettings = true } label: {
                        BottomButton(word: "Settings", symbol: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                    .accessibilityIdentifier("home-settings")
                    Spacer()
                }
            }
            .navigationDestination(isPresented: $pictureMap) { TodayMapScreen(all: expenses) }
            .navigationDestination(isPresented: $pictureStats) { StatisticsScreen() }
            .sheet(isPresented: $showSettings) {
                SettingsScreen(csv: csv)
            }
            .sheet(item: $draft, onDismiss: {
                // 1.62: Cancel on a typed expense gives the keyboard back (as before); Save does not.
                if keyboardBackOnCancel {
                    keyboardBackOnCancel = false
                    typingFocused = true
                }
            }) { d in
                EntryEditor(
                    draft: d,
                    currencies: currencyOptions,
                    visits: expenses.map(\.visit),
                    onSave: save,
                    onDelete: d.expense.map { e in { remove(e) } },
                    onSameAgain: d.expense.map { e in { sameAgain(e) } }
                )
            }
        }
        // 1.19 (his pick): Undo after a delete, a small bar at the bottom.
        .overlay(alignment: .bottom) {
            if let gone = deleted {
                HStack(spacing: 12) {
                    Text("Deleted \(gone.title)")
                        .lineLimit(1)
                        .accessibilityIdentifier("undo-text")
                    Spacer(minLength: 8)
                    Button {
                        context.insert(gone.restored())
                        withAnimation { deleted = nil }
                    } label: {
                        Text("Undo")
                            .fontWeight(.semibold)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .highPriorityGesture(TapGesture().onEnded {
                        context.insert(gone.restored())
                        withAnimation { deleted = nil }
                    })
                    .accessibilityIdentifier("undo-button")
                }
                .font(.subheadline)
                .foregroundStyle(.white)
                .padding(.leading, 16)
                .padding(.trailing, 2)
                .background(RoundedRectangle(cornerRadius: 12).fill(Looks.main))
                .shadow(radius: 4)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        // 1.9: a short vibration and a check mark when an expense is saved.
        .sensoryFeedback(.success, trigger: saves)
        .overlay(alignment: .top) {
            if showSaved {
                Label("Saved", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Looks.main))
                    .shadow(radius: 4)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .accessibilityIdentifier("home-saved")
            }
        }
        .onAppear {
            speech.onFinish = { handle($0) }
            if !ExpensesApp.isolated { location.refresh() }
            if [.wallet, .check, .edit].contains(ExpensesApp.picture.screen) {
                Task {
                    try? await Task.sleep(for: .milliseconds(700))
                    if ExpensesApp.picture.screen == .wallet { showWallet = true }
                    else if let e = expenses.first { draft = Draft(editing: e) }
                }
            }
            if ExpensesApp.picture.screen == .map || ExpensesApp.picture.screen == .statistics {
                // Picture mode: push the screen once the main screen is up.
                Task {
                    try? await Task.sleep(for: .milliseconds(700))
                    if ExpensesApp.picture.screen == .map { pictureMap = true } else { pictureStats = true }
                }
            }
            // 1.35: a UI test stands in for the long press on the app icon.
            let args = ProcessInfo.processInfo.arguments
            if ExpensesApp.uiTesting, let i = args.firstIndex(of: "-uiTestingQuickAction"), i + 1 < args.count {
                quickAction.pending = QuickActions.Kind(rawValue: args[i + 1])
            }
            if ExpensesApp.uiTesting && ProcessInfo.processInfo.arguments.contains("-uiTestingDictateRequest") {
                dictationRequest.pending = true
            }
            takeDictationRequest()
        }
        .onChange(of: dictationRequest.pending) { _, _ in takeDictationRequest() }
        // 1.35 (his ask): the Home Screen actions (long press on the app icon).
        .onAppear { takeQuickAction() }
        .onChange(of: quickAction.pending) { _, _ in takeQuickAction() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && !ExpensesApp.isolated { location.refresh() }
            if phase != .active { QuickActions.update(latest: latestExpense?.title) }
        }
        .task(id: expenses.count) {
            await rates.update(for: expenses.map(\.spend))
        }
    }

    /// 1.53 (his ask): everything on one line — the town, the cash wallet, the currency.
    private var header: some View {
        // 1.61 (his ask): no clock and no date here; the iPhone shows them itself. The town has their room.
        HStack(alignment: .center, spacing: 5) {
            HStack(spacing: 4) {
                Image(systemName: "location.fill").font(.footnote)
                // 1.53: the town only, so the one line has room.
                Text((location.placeName ?? TimeZone.current.identifier).split(separator: ",").first.map(String.init) ?? "")
                    .truncationMode(.tail)
                    .accessibilityIdentifier("home-place")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            Spacer(minLength: 0)
            Button { showWallet = true } label: {
                WalletBadge(text: cashText, share: cashShare, overspent: cashOverspent, low: cashLow)
            }
                .buttonStyle(.plain)
                .accessibilityLabel(cashOverspent ? "More cash spent than the wallet held. Tap for the wallet"
                                    : cashText.map { "Cash left: \($0)\(cashLow ? ", low" : ""). Tap for the wallet, press and hold for quick actions" } ?? "Wallet")
                .accessibilityIdentifier("home-cash")
                // 1.54: press and hold = the details; 1.56: and Count, Add cash, Pay cash.
                .contextMenu {
                    if let info = cashInfo {
                        ForEach(info, id: \.self) { Text($0) }
                    }
                    // The menu must be gone before the camera or a page can open.
                    Button {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { startCashCount(shownCurrency) }
                    } label: { Label("Count", systemImage: "camera") }
                    Button {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showCashOut = true }
                    } label: { Label("Add cash…", systemImage: "plus") }
                        .accessibilityIdentifier("home-cash-out")
                    Button {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { payCash(shownCurrency) }
                    } label: { Label("Pay cash", systemImage: "banknote") }
                }
            currencyButton
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        // 1.56: a count kept on this iPhone before 1.56 becomes the first event of its wallet.
        .onAppear { moveOldCashCount() }
        .listRowInsets(EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14))
        // The count opens only after the camera has gone, else the sheet may not show at all.
        .fullScreenCover(isPresented: $showCashCamera, onDismiss: {
            if let shot = cashShot { cashShot = nil; cashImage = CashImage(image: shot) }
        }) {
            CameraPicker { image in cashShot = image }
                .ignoresSafeArea()
        }
        .photosPicker(isPresented: $showCashLibrary, selection: $cashItem, matching: .images)
        .onChange(of: cashItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    cashImage = CashImage(image: image)
                } else {
                    cashTrouble = true
                }
                cashItem = nil
            }
        }
        .alert("Could not open that photo", isPresented: $cashTrouble) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try another photo, or take one with the camera.")
        }
        .sheet(isPresented: $showCashOut) {
            AddCashSheet(currency: shownCurrency, choices: Array(Set(cashCurrencies + [defaultCurrency])).sorted()) { amount, code, source in
                context.insert(CashEvent(kind: .add, amount: amount, currency: code, source: source))
                try? context.save()
            }
        }
        .sheet(isPresented: $showWallet) {
            WalletPage(preferred: defaultCurrency,
                       onCount: { code in DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { startCashCount(code) } },
                       onPayCash: { code in DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { payCash(code) } })
        }
        .sheet(item: $cashImage) { shot in
            CashCountSheet(image: shot.image, fallbackCurrency: countCurrency.isEmpty ? defaultCurrency : countCurrency) { total, currency in
                // 1.56 (his pick): what the wallet expected, before the count replaces it.
                let now = Date()
                let before = CashLedger.wallet(currency, moves: cashMoves, spends: cashSpends, at: now)
                let check = CashLedger.check(counted: total, currency: currency, moves: cashMoves, spends: cashSpends, at: now)
                context.insert(CashEvent(kind: .count, amount: total, currency: currency, date: now))
                try? context.save()
                // Review 1.56: an overspent wallet expected nothing, so "more than expected" would mean nothing.
                if let check, CashLedger.worthSaying(check.missing), !(before?.overspent ?? false) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        missingCash = MissingCash(missing: check.missing, expected: check.expected, counted: total,
                                                  currency: currency, countedAt: now)
                    }
                }
            }
        }
        .alert(missingCash.map { $0.title } ?? "", isPresented: Binding(get: { missingCash != nil }, set: { if !$0 { missingCash = nil } }),
               presenting: missingCash) { m in
            if m.missing > 0 {
                Button("Log \(WalletText.money(m.missing, m.currency)) as an expense") {
                    // The alert must be gone before the check sheet can open.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { logMissing(m) }
                }
                    .accessibilityIdentifier("missing-log")
                Button("Leave it", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: { m in
            Text(m.message)
        }
    }

    private var cashMoves: [CashMove] { cashEvents.map(\.move) }
    /// Review 1.56: only the expenses a wallet can look at (the list is newest first).
    private var cashSpends: [CashCount.Spend] {
        guard let from = CashLedger.earliestStart(cashMoves) else { return [] }
        return expenses.prefix { $0.date > from }
            .map { CashCount.Spend(amount: $0.amount, currency: $0.currency, date: $0.date, payment: $0.payment) }
    }
    private var cashCurrencies: [String] { CashLedger.currencies(cashMoves) }
    /// The wallet on the top line: the country's currency when it has one, else the one used last.
    private var shownCurrency: String { CashLedger.shown(cashMoves, preferring: defaultCurrency) ?? defaultCurrency }
    private var shownWallet: WalletState? {
        CashLedger.wallet(shownCurrency, moves: cashMoves, spends: cashSpends)
    }

    /// The text inside the wallet, e.g. "48 €" — what is left; nil before the first count or add.
    private var cashText: String? {
        // Picture mode: an invented count, so the guide shows the wallet with a sum.
        if ExpensesApp.picture.sample { return "640 kr" }
        return shownWallet.map { WalletText.money($0.left, $0.currency) }
    }

    private var cashOverspent: Bool {
        guard !ExpensesApp.picture.sample else { return false }
        return shownWallet?.overspent ?? false
    }

    private var cashLow: Bool {
        guard !ExpensesApp.picture.sample, let w = shownWallet else { return false }
        return CashLedger.isLow(w, level: CashLedger.levels(cashLowLevels)[w.currency])
    }

    private var cashShare: Double? {
        if ExpensesApp.picture.sample { return 0.7 }
        return shownWallet?.share
    }

    /// The lines shown when the wallet is pressed and held.
    private var cashInfo: [String]? {
        guard let w = shownWallet else { return nil }
        var lines: [String] = []
        if let at = w.countedAt, let n = w.counted { lines.append("Counted \(WalletText.when(at)): \(WalletText.money(n, w.currency))") }
        if w.added > 0 { lines.append("Added since: \(WalletText.money(w.added, w.currency))") }
        lines.append("Cash spent since: \(WalletText.money(w.spent, w.currency))")
        lines.append(w.overspent ? "Spent more than it held — count again" : "Left: \(WalletText.money(w.left, w.currency))")
        return lines
    }

    private func startCashCount(_ currency: String) {
        countCurrency = currency
        if ExpensesApp.uiTesting { cashImage = CashImage(image: Photos.testImage) }
        else if UIImagePickerController.isSourceTypeAvailable(.camera) { showCashCamera = true }
        else { showCashLibrary = true }
    }

    /// 1.56 (his pick): a new expense, already paid in cash, in the wallet's currency.
    private func payCash(_ currency: String) {
        let fix = location.fix
        let near = Places.nearest(at: fix, history: expenses.map(\.visit))
        var d = Draft(title: "", amountText: "", currency: currency, date: Date(), heard: "",
                      category: defaultCategory, payment: Payment.cash.rawValue,
                      visitedPlace: near?.place ?? "", fix: fix, area: location.placeName ?? "",
                      autoPlace: near?.place ?? "", autoPlaceMetres: near?.metres)
        d.loggedFix = fix
        d.settlePosition(visits: expenses.map(\.visit))
        draft = d
    }

    /// 1.56 (his pick): cash gone without an expense becomes one, to check and save like any other.
    private func logMissing(_ m: MissingCash) {
        let fix = location.fix
        var d = Draft(title: "Cash not logged", amountText: Draft.format(m.missing), currency: m.currency, date: Date(),
                      heard: "", category: defaultCategory, payment: Payment.cash.rawValue,
                      fix: fix, area: location.placeName ?? "")
        // Dated just before the count, which already holds the right sum, so it does not come off twice.
        d.date = m.countedAt.addingTimeInterval(-1)
        d.loggedAt = d.date
        d.loggedFix = fix
        draft = d
    }

    /// 1.56: the count kept on this iPhone (1.53–1.55) moves into the synced wallet, once.
    private func moveOldCashCount() {
        guard cashTotal >= 0, !ExpensesApp.picture.sample else { return }
        if cashEvents.isEmpty {
            let at = cashCountedAt > 0 ? Date(timeIntervalSince1970: cashCountedAt) : Date()
            context.insert(CashEvent(kind: .count, amount: cashTotal, currency: cashCurrency.isEmpty ? defaultCurrency : cashCurrency, date: at))
            // Review 1.56: the old count is forgotten only once the new one is safely saved.
            guard (try? context.save()) != nil else { return }
        }
        cashTotal = -1
    }
    private var typedEmpty: Bool { typed.trimmingCharacters(in: .whitespaces).isEmpty }

    private var currencyButton: some View {
        Menu {
            Picker("Currency", selection: $manualCurrency) {
                Text("Automatic (\(autoCurrency))").tag("")
                ForEach(currencyOptions, id: \.self) { Text($0).tag($0) }
            }
        } label: {
            Text(manualCurrency.isEmpty ? "\(defaultCurrency) · auto" : defaultCurrency)
                .bold()
                .padding(.horizontal, 8)
                .frame(height: 26)
                .background(Capsule().fill(Looks.main.opacity(0.15)))
        }
        .font(.footnote)
        .fixedSize()
        .accessibilityIdentifier("home-currency")
    }

    /// 1.11 (his ask "tighten things up"): the microphone on the left, the typing field beside it.
    private var dictation: some View {
        HStack(alignment: .center, spacing: 12) {
            Button {
                // 1.7: a fresh GPS fix while he speaks, for the expense he is about to log.
                if !speech.isRecording && !ExpensesApp.isolated { location.refresh() }
                speech.toggle(localeID: language)
            } label: {
                Image(systemName: speech.isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(.white)
                    .frame(width: 64, height: 64)
                    .background(Circle().fill(speech.isRecording ? Color.red : Looks.main))
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(speech.isRecording ? "Stop" : "Dictate expense")
            .accessibilityIdentifier("home-dictate")
            .accessibilityValue(ExpensesApp.uiTesting ? "requests \(testRequests)" : "")

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    TextField("…or type an expense", text: $typed)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.done)
                        .onSubmit { handle(typed) }
                        .focused($typingFocused)
                        .accessibilityIdentifier("home-type-field")
                    // 1.53 (his ask): Go is a full-colour capsule like Scan, same height.
                    Button { handle(typed) } label: {
                        Text("Go")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(height: 30)
                            .background(Capsule().fill(Looks.main.opacity(typedEmpty ? 0.45 : 1)))
                    }
                    .buttonStyle(.plain)
                    .fixedSize()
                    .disabled(typedEmpty)
                    .accessibilityIdentifier("home-type-go")
                }
                // 1.42 (his ask): scan a receipt — the photo is read and the check sheet opens filled in.
                HStack(spacing: 8) {
                    if scanning {
                        ProgressView().controlSize(.small)
                        Text("Reading the receipt…")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("home-scan-reading")
                    }
                    Spacer(minLength: 0)
                    Button { startScan() } label: {
                        // 1.45 (his ask): the icon alone.
                        Image(systemName: "doc.text.viewfinder")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(height: 30)
                            // 1.63: pale while a receipt is read, like Go when nothing is typed (the named colour does not grey by itself).
                            .background(Capsule().fill(Looks.main.opacity(scanning ? 0.45 : 1)))
                    }
                    .accessibilityLabel("Scan receipt")
                    .buttonStyle(.borderless)
                    .disabled(scanning)
                    .accessibilityIdentifier("home-scan-receipt")
                }
                // 1.4 (his ask): no hint any more — the line is there only while listening or for an error.
                if !statusText.isEmpty {
                    Text(statusText)
                        .font(.footnote)
                        .foregroundStyle(speech.errorMessage == nil ? Color.secondary : Color.red)
                        .lineLimit(3)
                        .accessibilityIdentifier("home-status")
                }
            }
        }
        .frame(maxWidth: .infinity)
        .listRowInsets(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
        .fullScreenCover(isPresented: $showScanCamera) {
            CameraPicker { image in
                // As with "Take photo" on the sheet: the picture also goes to Apple Photos.
                UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                scanReceipt(image)
            }
            .ignoresSafeArea()
        }
        .photosPicker(isPresented: $showScanLibrary, selection: $scanItem, matching: .images)
        .onChange(of: scanItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    scanReceipt(image)
                }
                scanItem = nil
            }
        }
    }

    /// 1.42: the camera where there is one (and a made-up picture in UI tests), else the photo library.
    private func startScan() {
        if ExpensesApp.uiTesting { scanReceipt(Photos.testImage) }
        else if UIImagePickerController.isSourceTypeAvailable(.camera) { showScanCamera = true }
        else { showScanLibrary = true }
    }

    private func scanReceipt(_ image: UIImage) {
        let made = Photos.both(image)
        guard let data = made.photo else { return }
        scanning = true
        Task {
            let lines = await ReceiptReader.lines(in: data)
            let guess = ReceiptParser.parse(lines: lines, now: Date(), calendar: .current)
            let title: String = guess.shop ?? ""
            let date: Date = guess.date ?? Date()
            let currency: String = guess.currency ?? defaultCurrency
            let fix = location.fix
            let later = Places.isLater(date: date, loggedAt: Date())
            let near = later ? nil : Places.nearest(at: fix, history: expenses.map(\.visit))
            var d = Draft(title: title, amountText: guess.total.map(Draft.format) ?? "",
                          currency: currency, date: date, heard: "",
                          category: Categories.initial(for: title, history: expenses.map(\.spend), default: defaultCategory),
                          visitedPlace: near?.place ?? "", fix: fix, area: location.placeName ?? "",
                          autoPlace: near?.place ?? "", autoPlaceMetres: near?.metres)
            d.photos.add(Shot(photo: data, thumb: made.thumb), as: .receipt)
            d.receiptNote = ReceiptReader.note(for: guess, currency: currency)
            d.itemsText = ReceiptItems.encode(ReceiptItems.parse(lines: lines))
            d.loggedFix = fix
            d.settlePosition(visits: expenses.map(\.visit))
            // 1.62: a receipt read meanwhile may replace a typed page: its page never asks for the keyboard.
            keyboardBackOnCancel = false
            draft = d
            scanning = false
        }
    }

    private var statusText: String {
        if let error = speech.errorMessage { return error }
        if speech.isRecording { return speech.transcript.isEmpty ? "Listening…" : speech.transcript }
        return ""
    }

    /// 1.10: this week, Monday (the iPhone's first weekday) to Sunday, in kronor per day.
    private var weekDays: [WeekBars.Day] { weekDays(containing: Date()) }

    /// 1.22: the seven days of the week that holds `date` (this week or last week).
    private func weekDays(containing date: Date) -> [WeekBars.Day] {
        let calendar = Calendar.current
        guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        let spends = expenses.map(\.spend)
        return (0..<7).compactMap { offset -> WeekBars.Day? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: week.start) else { return nil }
            let inDay = spends.filter { calendar.isDate($0.date, inSameDayAs: day) }
            let kronor: Double = Statistics.total(inDay, rates: rates.table, calendar: calendar).kronor
            return WeekBars.Day(date: day, kronor: kronor,
                                isToday: calendar.isDateInToday(day), isFuture: day > Date() && !calendar.isDateInToday(day))
        }
    }

    /// 1.25: a tap on a small card opens it (closing another); a tap on the open one closes it.
    private func toggle(_ kind: DayTile.Kind) {
        withAnimation { openTile = openTile == kind ? nil : kind }
    }

    /// Today's total in kronor (1.2: other currencies at the bank's rate of their day).
    private var todayTotal: String {
        todays.isEmpty ? "" : Money.text(Statistics.total(todays.map(\.spend), rates: rates.table, calendar: .current))
    }

    private var csv: String {
        let dateFormat = DateFormatter()
        dateFormat.dateFormat = "yyyy-MM-dd"
        let timeFormat = DateFormatter()
        timeFormat.dateFormat = "HH:mm"
        func quote(_ s: String) -> String { "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        func coordinate(_ value: Double?) -> String { value.map { String(format: "%.6f", $0) } ?? "" }
        var lines = ["Date,Time,Description,Category,Consumer,Paid,Place visited,Amount,Currency,Place,Time zone,Latitude,Longitude"]
        for e in expenses.reversed() {
            let tz = TimeZone(identifier: e.timeZoneID) ?? .current
            dateFormat.timeZone = tz
            timeFormat.timeZone = tz
            lines.append([dateFormat.string(from: e.date), timeFormat.string(from: e.date), e.title, e.category, e.consumer, e.paidBy.rawValue, e.visitedPlace,
                          String(format: "%.2f", e.amount), e.currency, e.place, e.timeZoneID,
                          coordinate(e.latitude), coordinate(e.longitude)].map(quote).joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    /// 1.35: the latest expense logged, for the "Same again" Home Screen action.
    private var latestExpense: Expense? { expenses.max { $0.createdAt < $1.createdAt } }

    /// 1.35 (his ask): a Home Screen action was chosen — do it once the main screen is up.
    private func takeQuickAction() {
        guard let kind = quickAction.pending else { return }
        quickAction.pending = nil
        showSettings = false
        switch kind {
        case .dictate:
            dictationRequest.pending = true
        case .type:
            keyboardBackOnCancel = false
            draft = nil
            Task {
                try? await Task.sleep(for: .milliseconds(500))
                typingFocused = true
            }
        case .map:
            keyboardBackOnCancel = false
            draft = nil
            pictureMap = true
        case .sameAgain:
            if let e = latestExpense { sameAgain(e) }
        }
    }

    /// The Shortcuts action (or the Action button) asked to dictate: start listening at once.
    private func takeDictationRequest() {
        guard dictationRequest.pending else { return }
        dictationRequest.pending = false
        keyboardBackOnCancel = false
        draft = nil
        showSettings = false
        if ExpensesApp.uiTesting {
            testRequests += 1
            return
        }
        // A moment for the app to be fully on screen after it was opened by the action.
        Task {
            try? await Task.sleep(for: .milliseconds(400))
            if !speech.isRecording { speech.toggle(localeID: language) }
        }
    }

    private func handle(_ text: String) {
        let sentence = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sentence.isEmpty else { return }
        let parsed = ExpenseParser.parse(sentence, defaultCurrency: defaultCurrency)
        let fix = location.fix
        // 1.35 (his ask): entered later, the phone is somewhere else — no place is filled in by itself.
        let later = Places.isLater(date: parsed.date, loggedAt: Date())
        let near = later ? nil : Places.nearest(at: fix, history: expenses.map(\.visit))
        var d = Draft(title: parsed.title, amountText: parsed.amount.map(Draft.format) ?? "",
                      currency: parsed.currency, date: parsed.date, heard: sentence,
                      category: Categories.initial(for: parsed.title, history: expenses.map(\.spend),
                                                   default: defaultCategory),
                      visitedPlace: near?.place ?? "",
                      fix: fix, area: location.placeName ?? "",
                      autoPlace: near?.place ?? "", autoPlaceMetres: near?.metres)
        d.loggedFix = fix
        d.settlePosition(visits: expenses.map(\.visit))
        // 1.62 (his pick, 25 Dec 2026): after Save the keyboard stays away. Before, the typing field kept
        // its cursor under the check page; when the page closed, iOS gave the keyboard back within a
        // second and it covered Map, Statistics and Settings. So the field lets go of the keyboard BEFORE
        // the page opens (the page then has nothing to give back), and only Cancel asks for it again.
        keyboardBackOnCancel = typingFocused
        typingFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        draft = d
        typed = ""
    }

    /// 1.9: the same expense again, now and here — opened for checking like any new one.
    private func sameAgain(_ e: Expense) {
        // 1.62: this page replaces a typed one that may still be open: it never asks for the keyboard.
        keyboardBackOnCancel = false
        let fix = location.fix
        var d = Draft(title: e.title, amountText: Draft.format(e.amount), currency: e.currency, date: Date(),
                      heard: "", category: e.category, consumer: e.consumer,
                      payment: e.paidBy.rawValue, visitedPlace: e.visitedPlace,
                      fix: fix, area: location.placeName ?? "")
        d.tagsText = Tags.shown(e.tags)
        // 1.60 (his ask): the sheet then fits the line to Steward's list of today.
        d.line = e.line
        d.fitsLine = true
        d.loggedFix = fix
        d.settlePosition(visits: expenses.map(\.visit))
        draft = d
    }

    private func save(_ d: Draft) {
        guard let amount = d.amount else { return }
        // 1.62: saved, so the keyboard stays away when the check page closes (see `handle`).
        keyboardBackOnCancel = false
        saves += 1
        withAnimation { showSaved = true }
        let shown = saves
        Task {
            // Long enough to see; in UI tests longer, so GitHub's slow simulator can catch it.
            try? await Task.sleep(for: .seconds(ExpensesApp.uiTesting ? 15 : 2.5))
            if saves == shown { withAnimation { showSaved = false } }
        }
        let title = d.title.trimmingCharacters(in: .whitespaces).isEmpty ? "Expense" : d.title
        if let e = d.expense {
            e.apply(d)
        } else {
            let e = Expense(title: title, amount: amount, currency: d.currency, date: d.date,
                            place: location.placeName ?? "", heard: d.heard, category: d.category, consumer: d.consumer,
                            payment: d.payment, fix: d.fix, visitedPlace: d.visitedPlace)
            e.photoSet = d.photos
            e.tags = Tags.stored(Tags.parse(d.tagsText))
            e.itemsText = d.itemsText
            e.line = d.line
            e.notes = d.storedNotes
            context.insert(e)
        }
    }
}

struct ExpenseRow: View {
    let expense: Expense
    var showsDate = false
    /// 1.20 (his ask): the This week and Last week lists show €10, not €10,00.
    var wholeAmount = false
    /// 1.21 (his yes): the week lists say which day — "Wed 10:24".
    var showsWeekday = false
    @EnvironmentObject private var rates: ExchangeRates

    /// 1.9: "≈ SEK 125" under an amount in another currency, at its day's rate.
    private var kronorText: String? {
        guard expense.currency != homeCurrency,
              let kronor = rates.table.kronor(expense.spend, calendar: .current) else { return nil }
        return "≈ " + Money.kronor(kronor)
    }

    private var when: String {
        if showsDate { return expense.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()) }
        if showsWeekday {
            return expense.date.formatted(.dateTime.weekday(.abbreviated)) + " " + expense.date.formatted(.dateTime.hour().minute())
        }
        return expense.date.formatted(.dateTime.hour().minute())
    }

    var body: some View {
        HStack(spacing: 10) {
            CategoryIcon(name: expense.category, size: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(expense.title)
                HStack(spacing: 6) {
                    // 1.36: "Card" when paid by card; cash, the usual, says nothing.
                    Text([when, expense.category, expense.line, expense.paidBy == .card ? "Card" : ""]
                            .filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ConsumerTag(name: expense.consumer)
                }
            }
            Spacer()
            // 1.13: a small copy of its photo.
            if let thumb = expense.rowThumb, let image = UIImage(data: thumb) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .accessibilityLabel("Photo")
            }
            VStack(alignment: .trailing, spacing: 0) {
                Group {
                    if wholeAmount {
                        Text(WholeAmount.rounded(expense.amount), format: .currency(code: expense.currency).precision(.fractionLength(0)))
                    } else {
                        Text(expense.amount, format: .currency(code: expense.currency))
                    }
                }
                    .bold()
                    .monospacedDigit()
                if let kronorText {
                    Text(kronorText)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct EntryEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Draft
    /// 1.49: the lines of each category in Steward's file (read when the sheet opens).
    @State private var stewardLines: [String: [String]] = [:]
    /// 1.60: Steward's file is being read; the category changed meanwhile, so the line waits for it.
    @State private var readingLines = false
    @State private var lineUnchecked = false
    @State private var showWhen = false
    @State private var pickedDate = Date()
    /// 1.41: reading a receipt photo.
    @State private var readingReceipt = false
    /// Review 1.56: photos still being added; Save waits for them.
    @State private var addingPhotos = 0
    @FocusState private var amountFocused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 1.60: his icon and colour per category, for the head card.
    @AppStorage(Looks.iconsKey) private var iconsText = ""
    @State private var receiptNote: String?
    private let currencies: [String]
    private let visits: [Visit]
    private let onSave: (Draft) -> Void
    private let onDelete: (() -> Void)?
    /// 1.9: an existing expense can be logged again now (main screen only: it needs the location).
    private let onSameAgain: (() -> Void)?
    /// 1.35: the places' small photos.
    @Query private var placePhotos: [PlacePhoto]
    /// 1.41: every expense, for the tag suggestions (the words he used most).
    @Query private var everyExpense: [Expense]

    init(draft: Draft, currencies: [String], visits: [Visit], onSave: @escaping (Draft) -> Void, onDelete: (() -> Void)?,
         onSameAgain: (() -> Void)? = nil) {
        self.onSameAgain = onSameAgain
        _draft = State(initialValue: draft)
        _receiptNote = State(initialValue: draft.receiptNote)
        self.currencies = currencies
        self.visits = visits
        self.onSave = onSave
        self.onDelete = onDelete
    }

    private var options: [String] {
        currencies.contains(draft.currency) ? currencies : currencies + [draft.currency]
    }

    /// 1.61 (his ask): choosing a category fills in its only line, also when he taps the one it already has.
    private var chosenCategory: Binding<String> {
        Binding(get: { draft.category }, set: { name in
            // The same category again only fills an empty line; it never takes a line away.
            if name == draft.category, !lineUnchecked, draft.line.isEmpty {
                if readingLines { draft.fitsLine = true }
                else { draft.line = StewardCategories.fittedLine("", category: name, in: stewardLines) }
            }
            draft.category = name
        })
    }

    private var stewardLinesOfCategory: [String] {
        draft.category.isEmpty ? [] : StewardCategories.lines(of: draft.category, in: stewardLines)
    }

    /// A small tinted label, like the currency on the main screen (category, consumer).
    private func pill(_ text: String, filled: Bool, color: Color, ink: Color? = nil, wide: Bool = false) -> some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(filled ? (ink ?? color) : Color.secondary)
            .frame(maxWidth: wide ? .infinity : nil, alignment: .leading)
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(Capsule().fill(filled ? color.opacity(0.15) : Color.secondary.opacity(0.12)))
    }

    /// 1.41 (his pick): the photo is read on the iPhone; what it found is put on the sheet and said below the
    /// photo, so he can check it. Nothing found = nothing changed.
    private func readReceipt() {
        // 1.56: every receipt photo is read, in order — a long receipt can take two photos.
        let pages = draft.photos.receipts.map(\.photo)
        guard !pages.isEmpty, !readingReceipt else { return }
        readingReceipt = true
        receiptNote = nil
        Task {
            var lines: [String] = []
            for page in pages { lines += await ReceiptReader.lines(in: page) }
            let guess = ReceiptParser.parse(lines: lines, now: Date(), calendar: .current)
            if let total = guess.total { draft.amountText = Draft.format(total) }
            if let code = guess.currency, options.contains(code) { draft.currency = code }
            if let shop = guess.shop {
                let t = draft.title.trimmingCharacters(in: .whitespaces)
                if t.isEmpty || t == "Expense" { draft.title = shop }
            }
            if let date = guess.date { draft.date = date }
            receiptNote = ReceiptReader.note(for: guess, currency: draft.currency)
            let found = ReceiptItems.parse(lines: lines)
            if !found.isEmpty { draft.itemsText = ReceiptItems.encode(found) }
            readingReceipt = false
        }
    }

    private var tagSuggestions: [String] {
        let typed = Tags.parse(draft.tagsText)
        return Tags.popular(everyExpense.map(\.tags), limit: 8).filter { !typed.contains($0) }
    }

    /// 1.59 (his ask): Notes, above the tags. Return makes a new line; only Save saves.
    private var notesRow: some View {
        HStack(spacing: 10) {
            RowIcon(symbol: "note.text", colour: .gray)
            TextField("Notes", text: $draft.notes, axis: .vertical)
                .lineLimit(1...6)
                .accessibilityIdentifier("entry-notes")
        }
    }

    private var tagsRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                RowIcon(symbol: "tag.fill", colour: .purple)
                TextField("Tags, like birthday or garden", text: $draft.tagsText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("entry-tags")
            }
            if !tagSuggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(tagSuggestions, id: \.self) { tag in
                            Button {
                                draft.tagsText = (Tags.parse(draft.tagsText) + [tag]).joined(separator: ", ")
                            } label: {
                                Text("#\(tag)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color.purple)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(Color.purple.opacity(0.15)))
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("entry-tag-suggestion-\(tag)")
                        }
                    }
                }
            }
        }
    }

    private var mapAmount: String {
        guard let amount = draft.amount else { return draft.amountText }
        return amount.formatted(.currency(code: draft.currency))
    }

    private func whenLabel(_ text: String) -> some View {
        Text(text)
            .monospacedDigit()
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(.primary)
            .padding(.horizontal, 8)
            .frame(minHeight: 32)
            .background(Capsule().fill(Color(.systemBackground).opacity(0.75)))
    }

    /// 1.60 (his ask): the sheet's colour is the category's own (steel blue while there is none).
    private var headColour: Color { headColourName.map(Looks.color) ?? Looks.place }
    /// The same colour for words: darker by day where the colour itself is too pale to read.
    private var headInk: Color { headColourName.map(Looks.ink) ?? Looks.place }

    /// nil = steel blue.
    private var headColourName: String? {
        guard !draft.category.isEmpty else { return nil }
        let name = CategoryLooks.look(for: draft.category, custom: CategoryLooks.decode(iconsText)).color
        return name == "red" ? nil : name   // a whole red card would look like an alarm
    }

    /// 1.60 (his asks 2, 3, 4): one card with what matters most — the description; the currency beside the
    /// sum, with Cash and Card on the same line; the date and time, with who it was for on the same line.
    private var headCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField("Description", text: $draft.title)
                .font(.headline)
                .accessibilityIdentifier("entry-title")
            // Very large text: Cash and Card go under the sum.
            let line = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 0))
            line {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    amountField
                    currencyMenu
                }
                // The empty space beside a short sum opens the sum too.
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: typeSize.isAccessibilitySize ? 0 : 34)
                    .contentShape(Rectangle())
                    .onTapGesture { amountFocused = true }
                    .layoutPriority(-1)   // only what the sum leaves over
                    .accessibilityHidden(true)
                PaymentButtons(selection: $draft.payment)
            }
            // Very large text: who it was for goes under the date instead of being cut off.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) {
                    whenButton
                    Spacer(minLength: 4)
                    ConsumerButtons(selection: $draft.consumer)
                }
                VStack(alignment: .leading, spacing: 6) {
                    whenButton
                    ConsumerButtons(selection: $draft.consumer)
                }
            }
        }
        .sheet(isPresented: $showWhen) {
            NavigationStack {
                DatePicker("Time", selection: $pickedDate)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .padding(.horizontal)
                    .accessibilityIdentifier("entry-time-picker")
                    .navigationTitle("Date and time")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { showWhen = false }
                                .accessibilityIdentifier("entry-time-cancel")
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                draft.date = pickedDate
                                showWhen = false
                            }
                            .accessibilityIdentifier("entry-time-done")
                        }
                    }
            }
            .presentationDetents([.large])
        }
        .listRowInsets(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
        .listRowBackground(
            ZStack {
                Color(.secondarySystemGroupedBackground)
                LinearGradient(colors: [headColour.opacity(0.34), headColour.opacity(0.12)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        )
    }

    /// 1.60: as wide as the sum itself, so the currency stands right after it; a long sum shrinks.
    private var amountField: some View {
        Text(draft.amountText.isEmpty ? "Amount" : draft.amountText)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(minWidth: 24, alignment: .leading)
            .hidden()
            .accessibilityHidden(true)
            .overlay(alignment: .leading) {
                TextField("Amount", text: $draft.amountText)
                    .keyboardType(.decimalPad)
                    .focused($amountFocused)
                    .minimumScaleFactor(0.5)
                    .padding(.trailing, -16)   // room for the cursor, so the sum is not made smaller
                    .accessibilityIdentifier("entry-amount")
            }
            .font(.system(.largeTitle, design: .rounded, weight: .bold))
            .monospacedDigit()
    }

    /// 1.60 (his ask): the currency after the sum, almost invisible.
    private var currencyMenu: some View {
        Menu {
            Picker("Currency", selection: $draft.currency) {
                ForEach(options, id: \.self) { Text($0).tag($0) }
            }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(draft.currency).font(.subheadline.weight(.semibold))
                Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.semibold))
            }
            .foregroundStyle(headInk)
            // A finger-sized place to tap, without making the line higher.
            .padding(.vertical, 8)
            .padding(.trailing, 10)
            .contentShape(Rectangle())
            .padding(.vertical, -8)
        }
        .tint(.primary)
        .fixedSize()
        .accessibilityLabel("Currency")
        .accessibilityValue(draft.currency)
        .accessibilityIdentifier("entry-currency")
    }

    /// 1.4 (his ask): the date and time without the word "Time"; a tap opens the calendar with the time underneath.
    private var whenButton: some View {
        Button {
            pickedDate = draft.date
            showWhen = true
        } label: {
            HStack(spacing: 5) {
                whenLabel(draft.date.formatted(.dateTime.day().month(.abbreviated).year()))
                whenLabel(draft.date.formatted(.dateTime.hour().minute()))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("entry-time")
    }

    var body: some View {
        NavigationStack { ScrollViewReader { scroller in
            Form {
                Group {
                if !draft.heard.isEmpty {
                    Section("Heard") {
                        // 1.4: a slim line (his ask: "the heard pill is too high").
                        Text(draft.heard).italic()
                            .foregroundStyle(.secondary)
                            .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
                            .accessibilityIdentifier("entry-heard")
                    }
                }
                Section {
                    headCard
                }
                Section {
                    // 1.4 (his ask): the category last, without the word "Category".
                    NavigationLink { CategoryChooser(selection: chosenCategory) } label: {
                        HStack(spacing: 10) {
                            CategoryIcon(name: draft.category, size: 30)
                            pill(draft.category.isEmpty ? "No category" : draft.category, filled: !draft.category.isEmpty, color: headColour, ink: headInk)
                                .accessibilityIdentifier("entry-category-value")
                        }
                    }
                    .accessibilityIdentifier("entry-category")
                    // 1.49: the line inside a Steward category, only when Steward's file has lines for it.
                    if !stewardLinesOfCategory.isEmpty {
                        NavigationLink { LineChooser(selection: $draft.line, lines: stewardLinesOfCategory) } label: {
                            HStack(spacing: 10) {
                                RowIcon(symbol: "list.bullet", colour: headColour)
                                pill(draft.line.isEmpty ? "No line" : draft.line, filled: !draft.line.isEmpty, color: headColour, ink: headInk)
                                    .accessibilityIdentifier("entry-line-value")
                            }
                        }
                        .accessibilityIdentifier("entry-line")
                    }
                    // 1.41 (his pick): his own tags, with the words he used most as small buttons to tap.
                    notesRow
                    tagsRow
                    // 1.7 (his ask): the place visited, a pill like the others; the places near
                    // this expense's GPS fix come first in the chooser.
                    // 1.60 (his ask 5): the whole line is the place's; Cash and Card moved up to the amount.
                    NavigationLink { PlaceChooser(selection: $draft.visitedPlace, fix: draft.fix, visits: visits) } label: {
                        HStack(spacing: 10) {
                            if !draft.visitedPlace.isEmpty,
                               let thumb = placePhotos.first(where: { $0.key == PlacePhoto.key(draft.visitedPlace) })?.thumb {
                                PlaceThumb(data: thumb, size: 30)
                                    .accessibilityIdentifier("entry-place-photo")
                            } else {
                                RowIcon(symbol: "mappin.and.ellipse", colour: Looks.place)
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                pill(draft.visitedPlace.isEmpty ? "No place" : draft.visitedPlace, filled: !draft.visitedPlace.isEmpty,
                                     color: Looks.place, wide: true)
                                    .lineLimit(1)
                                    .accessibilityIdentifier("entry-place-value")
                                // 1.8: says when the app filled the place in by itself, and how near.
                                if !draft.autoPlace.isEmpty, draft.visitedPlace == draft.autoPlace, let m = draft.autoPlaceMetres {
                                    Text("auto · \(Int(m.rounded())) m away")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .accessibilityIdentifier("entry-place-auto")
                                }
                            }
                        }
                    }
                    .accessibilityIdentifier("entry-place")
                    // 1.8 (concept A): a small map of where it was logged; a tap opens the big one (C).
                    if let fix = draft.fix {
                        NavigationLink {
                            ExpenseMapScreen(title: draft.title, amount: mapAmount, date: draft.date, area: draft.area,
                                             place: draft.visitedPlace, fix: fix)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                FixPreview(fix: fix)
                                // 1.35: says when the position is the place's own, not the phone's.
                                Label(draft.fixFromPlace ? "Position of \(draft.visitedPlace)"
                                          : [draft.area, fix.accuracyText ?? ""].filter { !$0.isEmpty }.joined(separator: " · ")
                                          .ifEmpty("Where it was logged"), systemImage: "mappin.and.ellipse")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .accessibilityIdentifier("entry-map-caption")
                            }
                        }
                        .accessibilityIdentifier("entry-map")
                    } else if draft.isLater {
                        // 1.35 (his ask): entered later, the phone's position would be wrong.
                        Text("Entered later: no position kept — the phone is somewhere else now. Choose a place to use its position.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("entry-map-later")
                    }
                }
                // 1.56 (his ask): several photos, receipts kept apart from keepsakes (1.13–1.55: one photo).
                ShotsSection(photos: $draft.photos, busy: $addingPhotos, onRead: { readReceipt() }, reading: readingReceipt, note: receiptNote)
                    .id("entry-photos")
                ReceiptItemsSection(itemsText: $draft.itemsText)
                if let onDelete {
                    Section {
                        if let onSameAgain {
                            // The new draft replaces this sheet with a fresh one.
                            Button { onSameAgain() } label: {
                                Label("Same again, now", systemImage: "arrow.clockwise")
                            }
                            .accessibilityIdentifier("entry-same-again")
                        }
                        Button("Delete expense", role: .destructive) {
                            onDelete()
                            dismiss()
                        }
                        .accessibilityIdentifier("entry-delete")
                    }
                }
                }
                .tightRows()
            }
            .tightList()
            // 1.35 (his ask): a chosen place's position wins; entered later keeps no phone position.
            // 1.60: read beside the screen, so a file still in iCloud never holds up the sheet.
            .task {
                guard !readingLines, stewardLines.isEmpty else { return }
                readingLines = true
                let read = await Task.detached(priority: .userInitiated) { StewardList.readLines() }.value
                stewardLines = read
                if lineUnchecked {
                    draft.line = StewardCategories.chosenLine(draft.line, category: draft.category, in: read)
                } else if draft.fitsLine || draft.expense == nil {
                    // 1.61: a new expense gets its category's only line; a saved one stays as it is.
                    draft.line = StewardCategories.fittedLine(draft.line, category: draft.category, in: read)
                }
                draft.fitsLine = false
                lineUnchecked = false
                readingLines = false
            }
            .onChange(of: draft.category) { _, _ in
                draft.fitsLine = false
                if readingLines {
                    lineUnchecked = true   // worked out when the list has arrived
                } else {
                    draft.line = StewardCategories.chosenLine(draft.line, category: draft.category, in: stewardLines)
                }
            }
            .onChange(of: draft.photos.receipts.isEmpty) { _, none in if none { receiptNote = nil } }
            .onChange(of: draft.visitedPlace) { _, _ in draft.settlePosition(visits: visits) }
            .onChange(of: draft.date) { _, _ in draft.settlePosition(visits: visits) }
            .navigationTitle(draft.expense == nil ? "New expense" : "Edit expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("entry-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        // The list has not arrived: a line of the category he left is not kept.
                        if lineUnchecked { draft.line = "" }
                        onSave(draft)
                        dismiss()
                    }
                    .disabled(draft.amount == nil || addingPhotos > 0)
                    .accessibilityIdentifier("entry-save")
                }
            }
            // Picture mode (-show check): the guide's picture shows the photo rows.
            .task {
                guard ExpensesApp.picture.screen == .check else { return }   // -show edit stays at the top
                try? await Task.sleep(for: .milliseconds(600))
                withAnimation { scroller.scrollTo("entry-photos", anchor: .center) }
            }
        } }
        .presentationDetents([.check, .edit].contains(ExpensesApp.picture.screen) ? [.large] : [.medium, .large])
    }
}

struct CSVExport: Transferable {
    let csv: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { item in
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("AMS Manual Expenses.csv")
            try item.csv.write(to: url, atomically: true, encoding: .utf8)
            return SentTransferredFile(url)
        }
    }
}

extension String {
    func ifEmpty(_ fallback: String) -> String { isEmpty ? fallback : self }
}

extension View {
    /// 1.23 (his ask): a week's five highest expenses get a light green row, like a highlighter.
    /// The value says "Top five" so the screen tests (and VoiceOver) can find them.
    @ViewBuilder func topFiveTint(_ on: Bool) -> some View {
        if on {
            self.listRowBackground(Looks.main.opacity(0.14))
                .accessibilityValue("Top five")
        } else {
            self
        }
    }
}

/// 1.25 (his pick 2 of 3): one of the three small cards under today's expenses — its name in
/// its own colour, the total in whole kronor, and the count (Yesterday) or seven tiny day bars
/// (the weeks). The open one is full colour with white writing; an empty one does nothing.
struct DayTile: View {
    enum Kind: String {
        case yesterday = "Yesterday", thisWeek = "This week", lastWeek = "Last week"
        /// 1.34: the card a picture-mode launch word opens.
        init?(pictureScreen: PictureMode.Screen?) {
            switch pictureScreen {
            case .yesterday: self = .yesterday
            case .thisWeek: self = .thisWeek
            case .lastWeek: self = .lastWeek
            default: return nil
            }
        }
        var id: String {
            switch self {
            case .yesterday: "yesterday"
            case .thisWeek: "this-week"
            case .lastWeek: "last-week"
            }
        }
        var color: Color {
            switch self {
            case .yesterday: .orange
            case .thisWeek: Looks.main
            case .lastWeek: .indigo
            }
        }
    }

    let kind: Kind
    let total: String
    let count: Int
    let days: [WeekBars.Day]?
    let isOpen: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 1) {
                Text(kind.rawValue)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(isOpen ? Color.white : kind.color)
                Text(total)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .foregroundStyle(isOpen ? Color.white : Color.primary)
                if let days {
                    MiniBars(days: days, color: isOpen ? .white : kind.color)
                } else {
                    Text(count == 1 ? "1 expense" : "\(count) expenses")
                        .font(.caption)
                        .foregroundStyle(isOpen ? Color.white.opacity(0.85) : Color.secondary)
                        .frame(height: 16, alignment: .bottomLeading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isOpen ? kind.color : Color(.secondarySystemGroupedBackground)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(count == 0)
        .opacity(count == 0 ? 0.5 : 1)
        .accessibilityLabel("\(kind.rawValue), \(total)")
        .accessibilityValue(count == 1 ? "1 expense" : "\(count) expenses")
        .accessibilityAddTraits(isOpen ? .isSelected : [])
        .accessibilityIdentifier("day-tile-\(kind.id)")
    }
}

/// 1.25: the week's seven days as tiny bars inside a small card (Monday first).
struct MiniBars: View {
    let days: [WeekBars.Day]
    let color: Color

    var body: some View {
        let top: Double = max(days.map(\.kronor).max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(days) { day in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(color.opacity(day.isFuture || day.kronor == 0 ? 0.25 : 0.55))
                    .frame(width: 6, height: day.kronor > 0 ? max(3, CGFloat(day.kronor / top) * 16) : 2)
            }
        }
        .frame(height: 16, alignment: .bottom)
    }
}

/// 1.24 (his yes): "▭ = the 5 highest" — the screen says what the tinted rows are.
struct TopFiveNote: View {
    let name: String

    var body: some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 3)
                .fill(Looks.main.opacity(0.14))
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(Looks.main.opacity(0.4), lineWidth: 0.5))
                .frame(width: 16, height: 10)
            Text("= the 5 highest")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("\(name)-top-note")
    }
}

/// 1.10: the week's seven small bars on the Today card — today in full colour, earlier days
/// lighter, days still to come a grey stub; each bar's height is its day's share of the
/// week's highest day.
struct WeekBars: View {
    struct Day: Identifiable {
        let date: Date
        let kronor: Double
        let isToday: Bool
        let isFuture: Bool
        var id: Date { date }
    }

    let days: [Day]
    var label = "This week by day"
    var identifier = "today-week-bars"
    private let barHeight: CGFloat = 52

    var body: some View {
        let top: Double = max(days.map(\.kronor).max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(days) { day in
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color(day))
                        .frame(width: 11, height: height(day, top: top))
                        .frame(height: barHeight, alignment: .bottom)
                    Text(day.date.formatted(.dateTime.weekday(.narrow)))
                        .font(.system(size: 10, weight: day.isToday ? .bold : .regular))
                        .foregroundStyle(day.isToday ? Looks.main : Color.secondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(days.map { "\($0.date.formatted(.dateTime.weekday(.abbreviated))) \(Money.kronor($0.kronor))" }
            .joined(separator: ", "))
        .accessibilityIdentifier(identifier)
    }

    private func height(_ day: Day, top: Double) -> CGFloat {
        guard day.kronor > 0 else { return 4 }
        let share: Double = day.kronor / top
        return max(6, CGFloat(share) * barHeight)
    }

    /// 1.23 (his ask): today's bar is as light as the other days — only its letter is marked.
    private func color(_ day: Day) -> Color {
        if day.isFuture || day.kronor == 0 { return Color.secondary.opacity(0.2) }
        return Looks.main.opacity(0.35)
    }
}

/// 1.53 (his ask): a thin frame around the Today panel. Each row draws its part of the frame —
/// the sides always, the top on the first row, the bottom on the last — so swipes and rows stay as they were.
struct FramedRow: View {
    let top: Bool
    let bottom: Bool
    private let radius: CGFloat = 26
    private let line: CGFloat = 1

    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: top ? radius : 0, bottomLeadingRadius: bottom ? radius : 0,
                                           bottomTrailingRadius: bottom ? radius : 0, topTrailingRadius: top ? radius : 0)
        ZStack {
            Color(.secondarySystemGroupedBackground)
            shape
                .strokeBorder(Looks.main.opacity(0.55), lineWidth: line)
                // Open edges are pushed outside the row, so the frame runs on unbroken from row to row.
                .padding(.top, top ? 0 : -2)
                .padding(.bottom, bottom ? 0 : -2)
        }
        .clipped()
    }
}

/// 1.53: a button in the bottom bar — its symbol over its word.
struct BottomButton: View {
    let word: String
    let symbol: String

    var body: some View {
        VStack(spacing: 1) {
            Image(systemName: symbol).font(.system(size: 20)).frame(height: 24)
            Text(word).font(.caption2)
        }
        .frame(minWidth: 64)
    }
}

/// 1.53: the photo to count, as a sheet item.
struct CashImage: Identifiable {
    let id = UUID()
    let image: UIImage
}
