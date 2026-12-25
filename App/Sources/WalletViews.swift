import ExpenseCore
import SwiftData
import SwiftUI

/// 1.56 (his picks): the wallet's own page — tap the brown wallet on the top line. One wallet per
/// currency; what is left, when it was counted, what was added and spent since; Pay cash, Add cash,
/// Count; a low-cash level; and every count and Add cash, newest first.
enum WalletText {
    static let signs = ["EUR": "€", "SEK": "kr", "USD": "$", "GBP": "£", "NOK": "kr", "DKK": "kr", "CHF": "CHF"]

    /// "640 kr", "12.50 €".
    static func money(_ amount: Double, _ currency: String) -> String {
        let sign = signs[currency] ?? currency
        return sign.isEmpty ? CashCount.short(amount) : "\(CashCount.short(amount)) \(sign)"
    }

    static func when(_ date: Date) -> String {
        let day = Calendar.current.isDateInToday(date) ? "today"
            : Calendar.current.isDateInYesterday(date) ? "yesterday"
            : date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        return "\(day) at \(date.formatted(.dateTime.hour().minute()))"
    }

    /// The yellow of a low wallet: dark letters on it, by day and by night.
    static let lowYellow = Color(red: 0.98, green: 0.80, blue: 0.18)
}

struct WalletPage: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \CashEvent.date, order: .reverse) private var events: [CashEvent]
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @AppStorage("cashLowLevels") private var levelsText = ""
    let preferred: String
    /// The page closes first, then the main screen opens the camera or the check sheet.
    let onCount: (String) -> Void
    let onPayCash: (String) -> Void
    @State private var currency = ""
    @State private var showAdd = false
    @State private var levelText = ""
    @State private var removing: CashEvent?

    private var moves: [CashMove] { events.map(\.move) }
    /// Only the expenses a wallet can look at (the list is newest first).
    private var spends: [CashCount.Spend] {
        guard let from = CashLedger.earliestStart(moves) else { return [] }
        return expenses.prefix { $0.date > from }
            .map { CashCount.Spend(amount: $0.amount, currency: $0.currency, date: $0.date, payment: $0.payment) }
    }
    private var wallets: [String] { CashLedger.currencies(moves) }
    private var wallet: WalletState? { CashLedger.wallet(currency, moves: moves, spends: spends) }
    private var level: Double? { CashLedger.levels(levelsText)[currency] }

    var body: some View {
        NavigationStack {
            List {
                Group {
                if wallets.count > 1 {
                    Picker("Wallet", selection: $currency) {
                        ForEach(wallets, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                    .accessibilityIdentifier("wallet-currency")
                }
                Section { summary }
                Section { buttons }
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                Section {
                    HStack {
                        Text("Warn below")
                        TextField("none", text: $levelText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("wallet-low-level")
                        Text(currency).foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("Below this amount the wallet turns yellow. Empty: no warning.")
                }
                history
                }
                .tightRows()
            }
            .tightList()
            .navigationTitle("Wallet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.accessibilityIdentifier("wallet-done")
                }
            }
            .onAppear {
                currency = CashLedger.shown(moves, preferring: preferred) ?? preferred
                levelText = level.map(CashCount.short) ?? ""
            }
            .onChange(of: currency) { _, _ in levelText = level.map(CashCount.short) ?? "" }
            .onChange(of: levelText) { _, text in
                var all = CashLedger.levels(levelsText)
                let v = Budget.parse(text)
                all[currency] = v > 0 ? v : nil
                levelsText = CashLedger.levelsText(all)
            }
            .confirmationDialog(removing.map { $0.kind == "add" ? "Remove this Add cash?" : "Remove this count?" } ?? "",
                                isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                                titleVisibility: .visible, presenting: removing) { e in
                Button("Remove", role: .destructive) {
                    context.delete(e)
                    try? context.save()
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text("The wallet is worked out again without it. This cannot be undone.")
            }
            .sheet(isPresented: $showAdd) {
                AddCashSheet(currency: currency, choices: Array(Set(wallets + [preferred])).sorted()) { amount, code, source in
                    context.insert(CashEvent(kind: .add, amount: amount, currency: code, source: source))
                    try? context.save()
                    currency = code
                }
            }
        }
    }

    @ViewBuilder private var summary: some View {
        if let w = wallet {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(w.overspent ? "Count again" : WalletText.money(w.left, w.currency))
                        .font(.largeTitle.weight(.bold)).monospacedDigit()
                        .foregroundStyle(w.overspent ? WalletBadge.deepOrange : .primary)
                        .accessibilityIdentifier("wallet-left")
                    Text(w.overspent ? "" : "left").foregroundStyle(.secondary)
                    Spacer()
                }
                Capsule().fill(Color.brown.opacity(0.2)).frame(height: 4)
                    .overlay(alignment: .leading) {
                        GeometryReader { g in Capsule().fill(Color.brown).frame(width: g.size.width * w.share) }
                    }
                    .accessibilityHidden(true)
                if w.overspent {
                    Text("More cash was spent than the wallet held. Count it, or add the cash you took.")
                        .font(.footnote).foregroundStyle(WalletBadge.deepOrange)
                } else if CashLedger.isLow(w, level: level) {
                    Text("Low: below \(WalletText.money(level ?? 0, w.currency))")
                        .font(.footnote.weight(.semibold)).foregroundStyle(.black)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(Capsule().fill(WalletText.lowYellow))
                        .accessibilityIdentifier("wallet-low")
                }
                Group {
                    if let at = w.countedAt, let n = w.counted {
                        Text("Counted \(WalletText.when(at)): \(WalletText.money(n, w.currency))")
                    } else {
                        Text("Not counted yet: it started with the cash you added.")
                    }
                    if w.added > 0 { Text("Added since: \(WalletText.money(w.added, w.currency))") }
                    Text("Cash spent since: \(WalletText.money(w.spent, w.currency))")
                }
                .font(.subheadline).foregroundStyle(.secondary)
            }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text("No cash yet").font(.headline)
                Text("Count the cash in your pocket with a photo, or add what you took from a cash machine.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("wallet-empty")
        }
    }

    private var buttons: some View {
        HStack(spacing: 8) {
            walletButton("Pay cash", "banknote", filled: true, id: "wallet-pay") {
                dismiss()
                onPayCash(currency)
            }
            walletButton("Add cash", "plus", id: "wallet-add") { showAdd = true }
            walletButton("Count", "camera", id: "wallet-count") {
                dismiss()
                onCount(currency)
            }
        }
    }

    private func walletButton(_ title: String, _ symbol: String, filled: Bool = false, id: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol).font(.system(size: 20, weight: .semibold))
                Text(title).font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .foregroundStyle(filled ? Color.white : Color.brown)
            .background(RoundedRectangle(cornerRadius: 10).fill(filled ? Color.brown : Color.brown.opacity(0.15)))
        }
        .buttonStyle(.borderless)
        .accessibilityIdentifier(id)
    }

    @ViewBuilder private var history: some View {
        let mine = events.filter { $0.currency.uppercased() == currency }
        if !mine.isEmpty {
            Section {
                ForEach(Array(mine.prefix(50).enumerated()), id: \.element.id) { n, e in
                    HStack(spacing: 10) {
                        Image(systemName: e.kind == "add" ? "plus.circle" : "camera")
                            .foregroundStyle(.brown)
                            .frame(width: 22)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(e.kind == "add" ? "Added \(WalletText.money(e.amount, e.currency))"
                                                 : "Counted \(WalletText.money(e.amount, e.currency))")
                            Text([WalletText.when(e.date), e.source].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("wallet-event-\(n)")
                    .swipeActions {
                        Button("Remove", role: .destructive) { removing = e }
                    }
                }
            } header: {
                Text("Counts and cash added")
            } footer: {
                Text("Swipe a line to the left to remove it, for example when it was typed wrong.")
            }
        }
    }
}

/// 1.56 (his ask): put cash into the wallet — from a cash machine, the hotel stash, change back.
/// Replaces 1.55's "Cash out" page, which had no currency or source.
struct AddCashSheet: View {
    @Environment(\.dismiss) private var dismiss
    let currency: String
    let choices: [String]
    let onAdd: (Double, String, String) -> Void
    @State private var text = ""
    @State private var code = ""
    @State private var source = CashLedger.sources[0]
    @FocusState private var focused: Bool

    private var amount: Double { Budget.parse(text) }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section {
                    HStack {
                        Text("Amount")
                        TextField("0", text: $text)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .focused($focused)
                            .accessibilityIdentifier("cashout-amount")
                        if choices.count > 1 {
                            Picker("", selection: $code) {
                                ForEach(choices, id: \.self) { Text($0).tag($0) }
                            }
                            .labelsHidden()
                            .accessibilityIdentifier("cashout-currency")
                        } else {
                            Text(code).foregroundStyle(.secondary)
                        }
                    }
                    Picker("From", selection: $source) {
                        ForEach(CashLedger.sources, id: \.self) { Text($0).tag($0) }
                    }
                    .accessibilityIdentifier("cashout-source")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if !text.isEmpty && (amount <= 0 || amount > CashCount.maxValue) {
                            Text("Type an amount above 0, for example 500 or 12,50.")
                                .foregroundStyle(.orange)
                                .accessibilityIdentifier("cashout-hint")
                        }
                        Text("Added to what is in the wallet now. It is not an expense. To start from a real count, use Count.")
                    }
                }
                }
                .tightRows()
            }
            .tightList()
            .navigationTitle("Add cash")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.accessibilityIdentifier("cashout-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { onAdd(amount, code, source); dismiss() }
                        .disabled(amount <= 0 || amount > CashCount.maxValue)
                        .accessibilityIdentifier("cashout-add")
                }
            }
            .onAppear { if code.isEmpty { code = currency } }
            // A sheet that has just opened often drops an early focus: ask again a moment later.
            .task {
                try? await Task.sleep(for: .milliseconds(450))
                focused = true
            }
        }
        .presentationDetents([.medium])
    }
}

/// 1.56 (his pick): after a count, the difference from what the wallet expected.
struct MissingCash: Identifiable {
    let id = UUID()
    /// > 0: cash gone without an expense; < 0: more cash than expected.
    let missing: Double
    let expected: Double
    let counted: Double
    let currency: String
    /// When the count was saved: a logged missing expense is dated just before it.
    let countedAt: Date

    var title: String {
        missing > 0 ? "\(WalletText.money(missing, currency)) not logged"
                    : "\(WalletText.money(-missing, currency)) more than expected"
    }

    var message: String {
        let base = "The wallet expected \(WalletText.money(expected, currency)); you counted \(WalletText.money(counted, currency))."
        return missing > 0
            ? base + " Was cash spent without an expense? The count is saved either way."
            : base + " Perhaps cash came in, or an expense was paid by card but logged as cash. The count is saved."
    }
}

/// 1.56 (his pick): Statistics › Cash — the last six months: cash spent (in kronor), how many
/// times cash was added and from where, and each wallet now.
struct CashStatsScreen: View {
    @EnvironmentObject private var rates: ExchangeRates
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @Query(sort: \CashEvent.date, order: .reverse) private var events: [CashEvent]

    /// Cash expenses that have no exchange rate yet (offline, a new currency): not in the kronor sums.
    private var unconverted: Int {
        expenses.filter { $0.paidBy == .cash && rates.table.kronor($0.spend, calendar: .current) == nil }.count
    }

    private var months: [CashLedger.Month] {
        let cash = expenses.filter { $0.paidBy == .cash }
            .compactMap { e in rates.table.kronor(e.spend, calendar: .current).map { (date: e.date, kronor: $0) } }
        return CashLedger.months(cashKronor: cash, moves: events.map(\.move), now: Date(), calendar: .current)
    }

    /// Cash spent in a week, in kronor: 0 = this week, 1 = last week.
    private func week(_ back: Int) -> Double {
        let cal = Calendar.current
        guard let now = cal.dateInterval(of: .weekOfYear, for: Date()),
              let start = cal.date(byAdding: .weekOfYear, value: -back, to: now.start),
              let end = cal.date(byAdding: .weekOfYear, value: 1, to: start) else { return 0 }
        return expenses.filter { $0.paidBy == .cash && $0.date >= start && $0.date < end }
            .compactMap { rates.table.kronor($0.spend, calendar: cal) }.reduce(0, +)
    }

    private var wallets: [WalletState] {
        let moves = events.map(\.move)
        let spends = expenses.map { CashCount.Spend(amount: $0.amount, currency: $0.currency, date: $0.date, payment: $0.payment) }
        return CashLedger.currencies(moves).compactMap { CashLedger.wallet($0, moves: moves, spends: spends) }
    }

    var body: some View {
        List {
            Group {
            if !wallets.isEmpty {
                Section("Wallets now") {
                    ForEach(wallets, id: \.currency) { w in
                        HStack {
                            Image(systemName: "wallet.bifold").foregroundStyle(.brown)
                            Text(w.currency)
                            Spacer()
                            Text(w.overspent ? "Count again" : WalletText.money(w.left, w.currency))
                                .monospacedDigit()
                                .foregroundStyle(w.overspent ? WalletBadge.deepOrange : .primary)
                        }
                    }
                }
            }
            Section("Cash spent per week") {
                HStack { Text("This week"); Spacer(); Text(Money.kronor(week(0))).monospacedDigit() }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("cash-week-0")
                HStack { Text("Last week"); Spacer(); Text(Money.kronor(week(1))).monospacedDigit() }
                    .accessibilityElement(children: .combine)
            }
            Section {
                ForEach(Array(months.enumerated()), id: \.offset) { n, m in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(m.start.formatted(.dateTime.month(.wide).year()))
                            if m.adds > 0 {
                                Text(m.bySource.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)×" }.joined(separator: " · "))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Text(Money.kronor(m.spentKronor)).monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("cash-month-\(n)")
                }
            } header: {
                Text("Cash spent per month")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Expenses paid in cash, in kronor. The grey line: how often you added cash, and from where.")
                    if unconverted > 0 {
                        Text("\(unconverted) cash expenses have no exchange rate yet and are not in these sums.")
                            .foregroundStyle(.orange)
                    }
                }
            }
            }
            .tightRows()
        }
        .tightList()
        .navigationTitle("Cash")
        .navigationBarTitleDisplayMode(.inline)
    }
}
