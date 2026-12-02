import XCTest
@testable import ExpenseCore

final class Release138Tests: XCTestCase {
    var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    func day(_ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: m, day: d, hour: h))!
    }
    func spend(_ amount: Double, _ m: Int, _ d: Int, _ cat: String = "Café") -> Spend {
        Spend(title: "x", amount: amount, currency: "SEK", date: day(m, d), category: cat)
    }
    let rates = RateTable(kronorPer: [:])

    // Each day of the chart is split by category; empty days and categories are left out.
    func testADayIsSplitByCategory() {
        let items = [spend(40, 12, 2, "Café"), spend(100, 12, 2, "Groceries"), spend(10, 12, 2, "Café"), spend(5, 12, 1, "Home")]
        let out = Statistics.dailyByCategory(items, days: 3, now: day(12, 2), rates: rates, calendar: calendar)
        XCTAssertEqual(out.map(\.category), ["Home", "Groceries", "Café"])
        XCTAssertEqual(out.map(\.kronor), [5, 100, 50])
    }

    // On the 12th, this month is the 1st–12th and last month the 1st–12th as well.
    func testThisMonthMeetsTheSameDaysOfLastMonth() {
        let items = [spend(300, 12, 3), spend(100, 12, 12), spend(50, 12, 20),   // this month: the 20th is not yet
                     spend(200, 11, 5), spend(100, 11, 12), spend(999, 11, 13)]   // last month: the 13th is too late
        let c = Statistics.monthCompare(items, now: day(12, 12, 18), rates: rates, calendar: calendar)
        XCTAssertEqual(c.thisKronor, 400)
        XCTAssertEqual(c.lastKronor, 300)
        XCTAssertEqual(c.percent, 33)
        XCTAssertNil(Statistics.monthCompare([spend(10, 12, 1)], now: day(12, 12), rates: rates, calendar: calendar).percent)
    }

    // A backup comes back whole; restoring adds only what is missing, each once.
    func testABackupRestoresOnlyWhatIsMissing() throws {
        func e(_ title: String, _ at: Int) -> BackupExpense {
            BackupExpense(title: title, amount: 12.5, currency: "SEK", date: day(12, 2), timeZoneID: "UTC", place: "", heard: "",
                          createdAt: Date(timeIntervalSince1970: Double(at) + 0.123), category: "Café", consumer: "Me",
                          payment: "Card", latitude: 1, longitude: 2, locationAccuracy: nil, visitedPlace: "", photo: Data([1, 2]), photoThumb: nil)
        }
        let file = BackupFile(savedAt: day(12, 2), expenses: [e("a", 1), e("b", 2), e("b", 2)])
        let back = try Backup.decode(try Backup.encode(file))
        XCTAssertEqual(back, file)
        let missing = Backup.missing(in: back, existingKeys: [e("a", 1).key])
        XCTAssertEqual(missing.map(\.title), ["b"])
        XCTAssertThrowsError(try Backup.decode(Data("nope".utf8)))
        XCTAssertEqual(Backup.age(of: nil, now: day(12, 2), calendar: calendar).overdue, true)
        XCTAssertEqual(Backup.age(of: day(11, 18), now: day(12, 2), calendar: calendar).days, 14)
    }
}

final class Release140Tests: XCTestCase {
    // 1.40: the report's category shares add up to 1; a tiny share reads "<1 %".
    func testTheReportSharesAddUpToOne() {
        let cats = [CategoryTotal(name: "Groceries", count: 3, kronor: 750),
                    CategoryTotal(name: "Café", count: 9, kronor: 249),
                    CategoryTotal(name: "Other", count: 1, kronor: 1)]
        let report = MonthReport(interval: DateInterval(start: Date(), duration: 1), count: 13, total: KronorTotal(),
                                 categories: cats, days: [], items: [])
        XCTAssertEqual(report.shares, [0.75, 0.249, 0.001])
        XCTAssertEqual(report.shares.reduce(0, +), 1, accuracy: 0.0001)
        XCTAssertEqual(MonthReport.percentText(0.75), "75 %")
        XCTAssertEqual(MonthReport.percentText(0.001), "<1 %")
        XCTAssertEqual(MonthReport.percentText(0), "0 %")
    }
}
