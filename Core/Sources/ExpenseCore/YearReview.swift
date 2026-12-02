import Foundation

/// 1.41 (his pick): "Your year" — everything the year page shows, worked out without any screen.
public struct YearReview: Equatable, Sendable {
    public var year: Int
    public var count: Int
    public var total: Double
    /// Kronor per month, January first (12 values).
    public var months: [Double]
    /// The dearest day (nil when there are no expenses).
    public var dearestDay: (day: Date, kronor: Double)?
    /// The weekday (1 = Sunday … 7 = Saturday, as `Calendar`) with the most expenses.
    public var busiestWeekday: Int?
    /// The place visited most often (needs at least 2 visits).
    public var favouritePlace: (name: String, count: Int)?
    /// The single dearest expense.
    public var biggest: (title: String, kronor: Double)?
    public var categories: [CategoryTotal]
    public var tags: [TagTotal]
    public var activeDays: Int
    /// Kronor per day with an expense.
    public var perActiveDay: Double

    public static func == (a: YearReview, b: YearReview) -> Bool {
        a.year == b.year && a.count == b.count && a.total == b.total && a.months == b.months
            && a.busiestWeekday == b.busiestWeekday && a.categories == b.categories && a.tags == b.tags
            && a.activeDays == b.activeDays && a.dearestDay?.day == b.dearestDay?.day
            && a.dearestDay?.kronor == b.dearestDay?.kronor && a.favouritePlace?.name == b.favouritePlace?.name
            && a.biggest?.title == b.biggest?.title
    }

    public static func make(_ items: [Spend], year: Int, rates: RateTable, calendar: Calendar) -> YearReview {
        let inside = items.filter { calendar.component(.year, from: $0.date) == year }
        func kronor(_ s: Spend) -> Double { rates.kronor(s, calendar: calendar) ?? 0 }
        var months = [Double](repeating: 0, count: 12)
        var perDay: [Date: Double] = [:]
        var weekdays: [Int: Int] = [:]
        var places: [String: Int] = [:]
        var biggest: (String, Double)?
        for s in inside {
            let k = kronor(s)
            months[calendar.component(.month, from: s.date) - 1] += k
            perDay[calendar.startOfDay(for: s.date), default: 0] += k
            weekdays[calendar.component(.weekday, from: s.date), default: 0] += 1
            if !s.place.isEmpty { places[s.place, default: 0] += 1 }
            if biggest == nil || k > biggest!.1 { biggest = (s.title, k) }
        }
        let total = months.reduce(0, +)
        let dearest = perDay.max { ($0.value, $1.key) < ($1.value, $0.key) }
        let busiest = weekdays.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key
        let favourite = places.filter { $0.value >= 2 }.max { ($0.value, $1.key) < ($1.value, $0.key) }
        return YearReview(
            year: year, count: inside.count, total: total, months: months,
            dearestDay: dearest.map { ($0.key, $0.value) },
            busiestWeekday: busiest,
            favouritePlace: favourite.map { ($0.key, $0.value) },
            biggest: biggest.map { ($0.0, $0.1) },
            categories: Statistics.byCategory(inside, rates: rates, calendar: calendar),
            tags: Statistics.byTag(inside, rates: rates, calendar: calendar),
            activeDays: perDay.count,
            perActiveDay: perDay.isEmpty ? 0 : total / Double(perDay.count))
    }

    /// The years that have expenses, newest first.
    public static func years(_ items: [Spend], calendar: Calendar) -> [Int] {
        Array(Set(items.map { calendar.component(.year, from: $0.date) })).sorted(by: >)
    }
}
