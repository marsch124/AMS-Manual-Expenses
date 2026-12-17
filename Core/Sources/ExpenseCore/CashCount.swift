import Foundation

/// 1.53 (his ask): count the cash in a photo of his pocket or purse. The picture is read by
/// Apple's on-device model; the sum is always made here, never taken from the model.
public struct CashPiece: Equatable, Sendable {
    /// The face value of one note or coin, for example 20 or 0.5.
    public var value: Double
    /// How many of them are in the picture.
    public var count: Int

    public init(value: Double, count: Int) {
        self.value = value
        self.count = count
    }
}

public enum CashCount {
    /// Pieces cleaned up: nothing zero or negative, the same value joined, biggest first.
    public static func tidy(_ pieces: [CashPiece]) -> [CashPiece] {
        var byCents: [Int: Int] = [:]
        for p in pieces where p.value.isFinite && p.value > 0 && p.value <= maxValue && p.count > 0 {
            let cents = Int((p.value * 100).rounded())
            guard cents > 0 else { continue }
            byCents[cents] = min(maxCount, byCents[cents, default: 0] + min(p.count, maxCount))
        }
        return byCents.map { CashPiece(value: Double($0.key) / 100, count: $0.value) }.sorted { $0.value > $1.value }
    }

    /// Anything above these is a misreading, not money in a pocket.
    public static let maxValue = 100_000.0
    public static let maxCount = 99

    /// The sum, to the cent.
    public static func total(_ pieces: [CashPiece]) -> Double {
        let cents = tidy(pieces).reduce(0) { $0 + Int(($1.value * 100).rounded()) * $1.count }
        return Double(cents) / 100
    }

    /// The short text inside the wallet: whole amounts without cents ("85"), else two decimals ("12.50").
    public static func short(_ total: Double) -> String {
        let cents = Int((total * 100).rounded())
        if cents % 100 == 0 { return String(cents / 100) }
        return String(format: "%.2f", Double(cents) / 100)
    }

    /// One logged expense, as far as the wallet cares.
    public struct Spend: Sendable {
        public var amount: Double
        public var currency: String
        public var date: Date
        public var payment: String
        public init(amount: Double, currency: String, date: Date, payment: String) {
            self.amount = amount; self.currency = currency; self.date = date; self.payment = payment
        }
    }

    /// 1.54 (his ask): what is left in the wallet — the last count minus the cash expenses in the
    /// same currency logged after it. Card expenses and other currencies do not count.
    /// `left` never goes below 0; `share` is left ÷ counted, 0…1, for the line under the wallet.
    public static func left(counted: Double, currency: String, since: Date, spends: [Spend])
        -> (left: Double, spent: Double, share: Double) {
        let code = currency.trimmingCharacters(in: .whitespaces).uppercased()
        let cents = spends.reduce(0) { sum, s in
            guard !code.isEmpty, s.currency.trimmingCharacters(in: .whitespaces).uppercased() == code, s.date > since, Payment(stored: s.payment) == .cash,
                  s.amount.isFinite, s.amount > 0, s.amount <= maxValue else { return sum }
            return sum + Int((s.amount * 100).rounded())
        }
        let spent = Double(cents) / 100
        let left = max(0, ((counted - spent) * 100).rounded() / 100)
        let share = counted > 0 ? min(1, left / counted) : 0
        return (left, spent, share)
    }

    /// 1.55 (his yes): cash taken out (or got back) goes into the wallet. The new start is what is
    /// left now plus the amount, counted from now on — so an overspent wallet starts clean again.
    public static func afterCashOut(left: Double, amount: Double) -> Double {
        guard amount.isFinite, amount > 0, amount <= maxValue else { return left }
        return (max(0, left) * 100 + amount * 100).rounded() / 100
    }

    /// 1.55: more cash spent since the count than was counted — the wallet asks to be counted again.
    public static func overspent(counted: Double, spent: Double) -> Bool {
        spent > counted
    }
}
