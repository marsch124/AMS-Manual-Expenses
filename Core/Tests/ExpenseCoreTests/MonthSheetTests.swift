import XCTest
@testable import ExpenseCore

final class MonthSheetTests: XCTestCase {
    private var utc: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ mi: Int = 0) -> Date {
        utc.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: mi))!
    }
    private func row(_ title: String = "Milk", kronor: Double? = 12.5) -> SheetRow {
        SheetRow(date: date(2026, 12, 2, 12), title: title, category: "Food", consumer: "Me",
                 payment: "Card", place: "ICA", tags: "", amount: 12.5, currency: "SEK", kronor: kronor)
    }
    private func str(_ parts: [(path: String, data: Data)], _ path: String) -> String {
        String(decoding: parts.first { $0.path == path }!.data, as: UTF8.self)
    }

    func testRequiredPathsAndWellFormed() {
        let parts = MonthSheet.parts(monthTitle: "December 2026", rows: [row(), row(kronor: nil)],
                                     categories: [SheetCategory(name: "Food", kronor: 12.5)], calendar: utc)
        let paths = Set(parts.map(\.path))
        for p in ["[Content_Types].xml", "_rels/.rels", "xl/workbook.xml", "xl/_rels/workbook.xml.rels",
                  "xl/styles.xml", "xl/worksheets/sheet1.xml", "xl/worksheets/sheet2.xml",
                  "xl/drawings/drawing1.xml", "xl/drawings/_rels/drawing1.xml.rels",
                  "xl/charts/chart1.xml", "xl/worksheets/_rels/sheet1.xml.rels"] {
            XCTAssertTrue(paths.contains(p), p)
        }
        XCTAssertEqual(parts.first?.path, "[Content_Types].xml")
        for part in parts {
            let p = XMLParser(data: part.data)
            XCTAssertTrue(p.parse(), "\(part.path): \(String(describing: p.parserError))")
        }
    }

    func testEscapingAndInvalidCharacters() {
        let parts = MonthSheet.parts(monthTitle: "A & B <\"x\"> 'y'\u{0001}", rows: [], categories: [], calendar: utc)
        let s = str(parts, "xl/worksheets/sheet1.xml")
        XCTAssertTrue(s.contains("A &amp; B &lt;&quot;x&quot;&gt; &apos;y&apos;"))
        XCTAssertFalse(s.contains("\u{0001}"))
        XCTAssertTrue(XMLParser(data: parts.first { $0.path == "xl/worksheets/sheet1.xml" }!.data).parse())
    }

    func testDateSerialAndTime() {
        let parts = MonthSheet.parts(monthTitle: "T", rows: [row()], categories: [], calendar: utc)
        let s = str(parts, "xl/worksheets/sheet2.xml")
        XCTAssertTrue(s.contains("<c r=\"A2\" s=\"4\"><v>46358</v></c>"), s)
        XCTAssertTrue(s.contains("<c r=\"J2\" s=\"5\"><v>0.5</v></c>"))
    }

    func testEmptyRowsStillValid() {
        let parts = MonthSheet.parts(monthTitle: "Empty", rows: [], categories: [], calendar: utc)
        XCTAssertTrue(str(parts, "xl/worksheets/sheet1.xml").contains("SUM(Expenses!K2:K2)"))
        for part in parts { XCTAssertTrue(XMLParser(data: part.data).parse(), part.path) }
    }
}
