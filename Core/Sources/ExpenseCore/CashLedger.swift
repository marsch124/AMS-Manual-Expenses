import Foundation

/// 1.56 (his picks): the wallet grows up. Every count and every "Add cash" is kept as an event
/// (synced through iCloud), one wallet per currency, with a low-cash level, a check for cash
/// spent but not logged, and cash figures for Statistics.
public struct CashMove: Equatable, Sendable {
    public enum Kind: String, Sendable { case count, add }
    public var kind: Kind
    public var amount: Double
    public var currency: String
    public var date: Date
    /// For an add: where the cash came from ("Cash machine", "Hotel stash", …).
    public var source: String

    public init(kind: Kind, amount: Double, currency: String, date: Date, source: String = "") {
        self.kind = kind; self.amount = amount; self.currency = currency; self.date = date; self.source = source
    }
}

/// One wallet (one currency) as it stands now.
public struct WalletState: Equatable, Sendable {
    public var currency: String
    /// What should be in it: the last count, plus cash added since, minus cash spent since —
    /// never below 0 (as in 1.55: cash added after overspending starts the wallet clean).
    public var left: Double
    /// What it held after the last count or Add cash (the full length of the line).
    public var filled: Double
    public var spent: Double
    /// When the last count was (nil: never counted, only added).
    public var countedAt: Date?
    public var counted: Double?
    public var added: Double
    /// left ÷ filled, 0…1, for the line along the wallet's bottom.
    public var share: Double { filled > 0 ? min(1, max(0, left) / filled) : 0 }
    /// More spent than there was since the last count or Add cash: the wallet asks to be counted.
    public var overspent: Bool
}

public enum CashLedger {
    public static let sources = ["Cash machine", "Hotel stash", "Change back", "Other"]

    static func code(_ s: String) -> String { s.trimmingCharacters(in: .whitespaces).uppercased() }
    static func cents(_ v: Double) -> Int { Int((v * 100).rounded()) }

    /// The currencies that have a wallet, the most recently used first.
    public static func currencies(_ moves: [CashMove]) -> [String] {
        var seen: [String] = []
        for m in moves.sorted(by: { $0.date > $1.date }) {
            let c = code(m.currency)
            if !c.isEmpty && !seen.contains(c) { seen.append(c) }
        }
        return seen
    }

    /// The wallet to show on the main screen: the one of the country's currency when there is one,
    /// else the one used last.
    public static func shown(_ moves: [CashMove], preferring currency: String) -> String? {
        let all = currencies(moves)
        return all.contains(code(currency)) ? code(currency) : all.first
    }

    /// Review 1.56: the earliest moment any wallet looks at — expenses before it never count, so the
    /// caller can pass only the newer ones (the list is newest first).
    public static func earliestStart(_ moves: [CashMove]) -> Date? {
        currencies(moves).compactMap { c -> Date? in
            let mine = moves.filter { code($0.currency) == c }
            return mine.filter { $0.kind == .count }.map(\.date).max() ?? mine.map(\.date).min()?.addingTimeInterval(-0.001)
        }.min()
    }

    /// One wallet now, or nil when it has no events.
    public static func wallet(_ currency: String, moves: [CashMove], spends: [CashCount.Spend], at now: Date = .distantFuture) -> WalletState? {
        let c = code(currency)
        let mine = moves.filter { code($0.currency) == c && $0.date <= now }.sorted { $0.date < $1.date }
        guard !mine.isEmpty else { return nil }
        let lastCount = mine.last { $0.kind == .count }
        let start = lastCount?.date ?? mine[0].date.addingTimeInterval(-0.001)
        // Walk through time: adds fill it, cash expenses empty it, never below 0.
        var steps: [(date: Date, cents: Int, isAdd: Bool)] = mine.filter { $0.kind == .add && $0.date > start }
            .map { ($0.date, cents($0.amount), true) }
        for s in spends where code(s.currency) == c && s.date > start && s.date <= now && Payment(stored: s.payment) == .cash
            && s.amount.isFinite && s.amount > 0 && s.amount <= CashCount.maxValue {
            steps.append((s.date, cents(s.amount), false))
        }
        steps.sort { $0.date == $1.date ? ($0.isAdd && !$1.isAdd) : $0.date < $1.date }
        var balance = lastCount.map { cents($0.amount) } ?? 0
        var filled = balance, spent = 0, added = 0, over = false
        for step in steps {
            if step.isAdd {
                balance += step.cents; added += step.cents; filled = balance; over = false
            } else {
                balance -= step.cents; spent += step.cents
                if balance < 0 { balance = 0; over = true }
            }
        }
        return WalletState(currency: c, left: Double(balance) / 100, filled: Double(filled) / 100,
                           spent: Double(spent) / 100, countedAt: lastCount?.date, counted: lastCount?.amount,
                           added: Double(added) / 100, overspent: over)
    }

    /// His pick 3: at a new count, what the wallet should have held, and the difference.
    /// `missing` > 0: that much cash went without an expense; < 0: more cash than expected.
    public static func check(counted: Double, currency: String, moves: [CashMove], spends: [CashCount.Spend], at now: Date)
        -> (expected: Double, missing: Double)? {
        guard let w = wallet(currency, moves: moves, spends: spends, at: now) else { return nil }
        return (w.left, Double(cents(w.left) - cents(counted)) / 100)
    }

    /// The difference is worth saying when it is at least 1 in that currency.
    public static func worthSaying(_ missing: Double) -> Bool { abs(missing) >= 1 }

    /// His pick 5: below his level (and not empty-and-overspent), the wallet turns yellow.
    public static func isLow(_ w: WalletState, level: Double?) -> Bool {
        guard let level, level > 0, !w.overspent else { return false }
        return w.left < level
    }

    /// Low-cash levels, kept as one text so they sync with the other settings: "EUR=20;SEK=200".
    public static func levels(_ text: String) -> [String: Double] {
        var out: [String: Double] = [:]
        for part in text.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1).map(String.init)
            if kv.count == 2, let v = Double(kv[1]), v > 0, !code(kv[0]).isEmpty { out[code(kv[0])] = v }
        }
        return out
    }

    public static func levelsText(_ levels: [String: Double]) -> String {
        levels.filter { $0.value > 0 }.sorted { $0.key < $1.key }
            .map { "\($0.key)=\(CashCount.short($0.value))" }.joined(separator: ";")
    }

    /// His pick 7: one month of cash — spent (in kronor, already converted by the caller) and
    /// how many times cash was added, by where it came from.
    public struct Month: Equatable, Sendable {
        public var start: Date
        public var spentKronor: Double
        public var adds: Int
        public var bySource: [String: Int]
    }

    /// The last `count` months, newest first. `cashKronor`: each cash expense's date and value in kronor.
    public static func months(cashKronor: [(date: Date, kronor: Double)], moves: [CashMove], now: Date,
                              count: Int = 6, calendar: Calendar) -> [Month] {
        guard let thisMonth = calendar.dateInterval(of: .month, for: now)?.start else { return [] }
        return (0..<count).compactMap { back -> Month? in
            guard let start = calendar.date(byAdding: .month, value: -back, to: thisMonth),
                  let end = calendar.date(byAdding: .month, value: 1, to: start) else { return nil }
            let spent = cashKronor.filter { $0.date >= start && $0.date < end }.reduce(0) { $0 + cents($1.kronor) }
            let adds = moves.filter { $0.kind == .add && $0.date >= start && $0.date < end }
            var by: [String: Int] = [:]
            for a in adds { by[a.source.isEmpty ? "Other" : a.source, default: 0] += 1 }
            return Month(start: start, spentKronor: Double(spent) / 100, adds: adds.count, bySource: by)
        }
    }
}
