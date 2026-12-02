import Foundation

/// 1.38: one category's kronor on one day (a coloured piece of a bar in the 30-day chart).
public struct DayCategoryKronor: Identifiable, Equatable, Sendable {
    public var day: Date
    public var category: String
    public var kronor: Double
    public var id: String { "\(day.timeIntervalSince1970)|\(category)" }
}

extension Statistics {
    /// The last `days` days (today the last), each split by category, in kronor. A day or a
    /// category with nothing is left out. Within a day the dearest category comes first.
    public static func dailyByCategory(_ items: [Spend], days: Int, now: Date, rates: RateTable,
                                       calendar: Calendar) -> [DayCategoryKronor] {
        let today = calendar.startOfDay(for: now)
        var result: [DayCategoryKronor] = []
        for back in (0..<days).reversed() {
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { continue }
            let inside = items.filter { calendar.isDate($0.date, inSameDayAs: day) }
            for c in byCategory(inside, rates: rates, calendar: calendar) where c.kronor > 0 {
                result.append(DayCategoryKronor(day: day, category: c.name, kronor: c.kronor))
            }
        }
        return result
    }
}
