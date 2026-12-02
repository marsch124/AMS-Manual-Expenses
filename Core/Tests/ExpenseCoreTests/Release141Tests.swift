import XCTest
@testable import ExpenseCore

final class Release141Tests: XCTestCase {
    var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    func day(_ y: Int, _ m: Int, _ d: Int) -> Date { calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))! }
    let rates = RateTable(kronorPer: [:])

    // Tags: words with commas, spaces, # and capitals become one clean list, each once.
    func testTagsAreCleanedAndCounted() {
        XCTAssertEqual(Tags.parse("Birthday, #Garden gift  birthday"), ["birthday", "garden", "gift"])
        XCTAssertEqual(Tags.stored(["a", "b"]), "a,b")
        XCTAssertEqual(Tags.popular(["a,b", "b", "b,c"], limit: 2), ["b", "a"])
        let items = [Spend(title: "x", amount: 100, currency: "SEK", date: day(2026, 3, 1), tags: ["garden", "gift"]),
                     Spend(title: "y", amount: 50, currency: "SEK", date: day(2026, 3, 2), tags: ["gift"])]
        let t = Statistics.byTag(items, rates: rates, calendar: calendar)
        XCTAssertEqual(t.map(\.name), ["gift", "garden"])
        XCTAssertEqual(t.map(\.kronor), [150, 100])
    }

    // Receipt: total from the "att betala" line, not the biggest unrelated number; date, shop and currency.
    func testAReceiptGivesShopTotalAndDate() {
        let lines = ["COOP KONSUM", "Org.nr 556000-0000", "Mjölk  19,90", "Bröd  35,00", "Moms 25 %  11,00",
                    "Att betala  1 234,50", "Kort  1234,50", "2026-11-28 17:42", "SEK"]
        let g = ReceiptParser.parse(lines: lines, now: day(2026, 12, 2), calendar: calendar)
        XCTAssertEqual(g.total, 1234.50)
        XCTAssertEqual(g.shop, "Coop Konsum")
        XCTAssertEqual(g.currency, "SEK")
        XCTAssertEqual(g.date, day(2026, 11, 28))
        // dd.mm.yyyy and English decimals; a date in the future is not believed.
        let g2 = ReceiptParser.parse(lines: ["Café Luna", "TOTAL 12.50 EUR", "03.12.2027", "01.11.2026"], now: day(2026, 12, 2), calendar: calendar)
        XCTAssertEqual(g2.total, 12.50)
        XCTAssertEqual(g2.currency, "EUR")
        XCTAssertEqual(g2.date, day(2026, 11, 1))
    }

    // Your year: totals per month, the dearest day, the place visited most (at least 2 visits), the weekday.
    func testYourYearFindsTheHighlights() {
        let items = [Spend(title: "a", amount: 100, currency: "SEK", date: day(2026, 1, 5), category: "Café", place: "Luna"),
                     Spend(title: "b", amount: 700, currency: "SEK", date: day(2026, 1, 5), category: "Home", place: "Luna"),
                     Spend(title: "c", amount: 50, currency: "SEK", date: day(2026, 3, 9), category: "Café", place: "Kiosk"),
                     Spend(title: "old", amount: 999, currency: "SEK", date: day(2025, 3, 9))]
        let y = YearReview.make(items, year: 2026, rates: rates, calendar: calendar)
        XCTAssertEqual(y.count, 3)
        XCTAssertEqual(y.total, 850)
        XCTAssertEqual(y.months[0], 800)
        XCTAssertEqual(y.months[2], 50)
        XCTAssertEqual(y.dearestDay?.day, day(2026, 1, 5).startOfDay(calendar))
        XCTAssertEqual(y.dearestDay?.kronor, 800)
        XCTAssertEqual(y.favouritePlace?.name, "Luna")
        XCTAssertEqual(y.biggest?.title, "b")
        XCTAssertEqual(y.activeDays, 2)
        XCTAssertEqual(YearReview.years(items, calendar: calendar), [2026, 2025])
    }
}

private extension Date {
    func startOfDay(_ calendar: Calendar) -> Date { calendar.startOfDay(for: self) }
}

final class ZipArchiveTests: XCTestCase {
    // 1.41: the zip has the known CRC of "123456789" and a real zip is written; the Excel parts zip as one file.
    func testAZipHoldsItsFiles() throws {
        XCTAssertEqual(ZipArchive.crc32(Data("123456789".utf8)), 0xCBF43926)
        let zip = ZipArchive.data(entries: [("a.txt", Data("hello".utf8)), ("dir/b.txt", Data("world".utf8))])
        XCTAssertEqual(Array(zip.prefix(4)), [0x50, 0x4B, 0x03, 0x04])
        #if os(macOS)
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("zip-test-\(UUID().uuidString).zip")
        try zip.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        p.arguments = ["-t", url.path]
        let pipe = Pipe(); p.standardOutput = pipe; p.standardError = pipe
        try p.run(); p.waitUntilExit()
        XCTAssertEqual(p.terminationStatus, 0, String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "")
        #endif
    }
}
