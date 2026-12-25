import Charts
import ExpenseCore
import SwiftData
import SwiftUI

/// 1.41 (his pick): "Your year" — the year in one page: the total, the 12 months, the dearest day,
/// the weekday and the place that come up most, the dearest single expense, and where it went.
struct YearScreen: View {
    @Query(sort: \Expense.date) private var expenses: [Expense]
    @EnvironmentObject private var rates: ExchangeRates
    @AppStorage(Looks.iconsKey) private var iconsText = ""
    @State private var chosen: Int?

    /// The icon's orange-brown, for this page's headings and bars.
    private static let brand = Color(red: 0.824, green: 0.412, blue: 0.227)

    private var calendar: Calendar { .current }
    private var spends: [Spend] { expenses.map(\.spend) }
    private var years: [Int] { YearReview.years(spends, calendar: calendar) }
    private var year: Int { chosen ?? years.first ?? calendar.component(.year, from: Date()) }
    private var review: YearReview { YearReview.make(spends, year: year, rates: rates.table, calendar: calendar) }

    private func colour(_ category: String) -> Color {
        Looks.color(CategoryLooks.look(for: category, custom: CategoryLooks.decode(iconsText)).color)
    }

    var body: some View {
        let r = review
        List {
            Group {
            if years.count > 1 {
                Picker("Year", selection: Binding(get: { year }, set: { chosen = $0 })) {
                    ForEach(years, id: \.self) { Text(String($0)).tag($0) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("year-picker")
            }
            if r.count == 0 {
                Text("Nothing was logged in \(String(year)).")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("year-empty")
            } else {
                Section {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(year))
                            .font(.headline)
                            .foregroundStyle(Self.brand)
                        Text(Money.kronor(r.total))
                            .font(.system(.largeTitle, design: .rounded).weight(.bold))
                            .monospacedDigit()
                            .accessibilityIdentifier("year-total")
                        Text("\(r.count == 1 ? "1 expense" : "\(r.count) expenses") on \(r.activeDays) \(r.activeDays == 1 ? "day" : "days") · \(Money.kronor(r.perActiveDay)) on such a day")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("year-summary")
                    }
                }
                Section("Month by month") {
                    Chart(Array(r.months.enumerated()), id: \.offset) { index, kronor in
                        BarMark(x: .value("Month", monthName(index)), y: .value("Kronor", kronor))
                            .foregroundStyle(Self.brand.opacity(kronor == r.months.max() ? 1 : 0.55))
                    }
                    .chartXAxis { AxisMarks { AxisValueLabel().font(.caption2) } }
                    .frame(height: 150)
                    .padding(.vertical, 4)
                    .accessibilityIdentifier("year-months")
                }
                Section("Highlights") {
                    if let d = r.dearestDay {
                        highlight("calendar", .orange, "Dearest day",
                                  "\(d.day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))) · \(Money.kronor(d.kronor))",
                                  id: "year-dearest-day")
                    }
                    if let w = r.busiestWeekday {
                        highlight("clock.fill", .blue, "Most expenses on", calendar.weekdaySymbols[w - 1], id: "year-weekday")
                    }
                    if let p = r.favouritePlace {
                        highlight("mappin.circle.fill", .red, "Place you went to most", "\(p.name) · \(p.count)×", id: "year-place")
                    }
                    if let b = r.biggest {
                        highlight("star.fill", .pink, "Dearest single expense", "\(b.title) · \(Money.kronor(b.kronor))", id: "year-biggest")
                    }
                }
                Section("Where it went") {
                    let sum = r.categories.reduce(0) { $0 + $1.kronor }
                    StackedBar(colours: r.categories.map { colour($0.name) },
                               shares: r.categories.map { sum > 0 ? $0.kronor / sum : 0 })
                        .accessibilityIdentifier("year-stacked-bar")
                    ForEach(Array(r.categories.prefix(6).enumerated()), id: \.element.id) { index, c in
                        HStack(spacing: 8) {
                            CategoryIcon(name: c.name, size: 24)
                            Text(c.name.isEmpty ? "No category" : c.name)
                            Spacer()
                            Text("\(sum > 0 ? MonthReport.percentText(c.kronor / sum) : "0 %") · \(Money.kronor(c.kronor))")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityIdentifier("year-category-\(index)")
                    }
                }
                if !r.tags.isEmpty {
                    Section("Your tags") {
                        ForEach(Array(r.tags.prefix(5).enumerated()), id: \.element.id) { index, t in
                            HStack(spacing: 8) {
                                Image(systemName: "tag.fill").foregroundStyle(.purple)
                                Text("#\(t.name)")
                                Spacer()
                                Text("\(t.count)× · \(Money.kronor(t.kronor))")
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                            .accessibilityIdentifier("year-tag-\(index)")
                        }
                    }
                }
            }
            }
            .tightRows()
        }
        .tightList()
        .navigationTitle("Your year")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func monthName(_ index: Int) -> String {
        String(calendar.shortMonthSymbols[index].prefix(3))
    }

    private func highlight(_ symbol: String, _ colour: Color, _ title: String, _ value: String, id: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(colour.gradient))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.subheadline.weight(.semibold))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }
}
