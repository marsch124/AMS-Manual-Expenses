import Foundation

/// 1.38: this month so far against the same days of last month (a fair comparison:
/// on the 12th, the 1st to the 12th of last month).
public struct MonthCompare: Equatable, Sendable {
    public var thisKronor: Double
    public var lastKronor: Double
    /// Whole percent more (+) or less (−) than last month; nil when last month had nothing.
    public var percent: Int? {
        guard lastKronor > 0 else { return nil }
        return Int(((thisKronor - lastKronor) / lastKronor * 100).rounded())
    }
}

extension Statistics {
    public static func monthCompare(_ items: [Spend], now: Date, rates: RateTable, calendar: Calendar) -> MonthCompare {
        let thisMonth = calendar.dateInterval(of: .month, for: now)!
        let dayOfMonth = calendar.component(.day, from: now)
        let lastStart = calendar.date(byAdding: .month, value: -1, to: thisMonth.start)!
        let lastDays = calendar.range(of: .day, in: .month, for: lastStart)!.count
        // Last month's end: the same day number, or its last day when it is shorter.
        let lastEnd = calendar.date(byAdding: .day, value: min(dayOfMonth, lastDays), to: lastStart)!
        let thisItems = items.filter { $0.date >= thisMonth.start && $0.date <= now }
        let lastItems = items.filter { $0.date >= lastStart && $0.date < lastEnd }
        return MonthCompare(thisKronor: total(thisItems, rates: rates, calendar: calendar).kronor,
                            lastKronor: total(lastItems, rates: rates, calendar: calendar).kronor)
    }
}
