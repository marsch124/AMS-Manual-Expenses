import Foundation

extension MonthReport {
    /// 1.40: each category's share of the month's kronor (same order as `categories`; they add up to 1).
    /// All zeros when nothing has a value in kronor.
    public var shares: [Double] {
        let sum = categories.reduce(0) { $0 + $1.kronor }
        guard sum > 0 else { return categories.map { _ in 0 } }
        return categories.map { $0.kronor / sum }
    }

    /// "42 %", and "<1 %" for a small share that is not nothing.
    public static func percentText(_ share: Double) -> String {
        guard share > 0 else { return "0 %" }
        let whole = Int((share * 100).rounded())
        return whole == 0 ? "<1 %" : "\(whole) %"
    }
}
