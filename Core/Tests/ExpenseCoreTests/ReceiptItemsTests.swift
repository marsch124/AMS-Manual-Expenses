import XCTest
@testable import ExpenseCore

final class ReceiptItemsTests: XCTestCase {
    func testItemsAreFoundAndTotalsAreLeftOut() {
        let lines = ["COOP KONSUM", "Mjölk 1l  14,90", "2 x Bröd  38,00", "Ost Präst  89,50 A", "Summa  142,40",
                     "Moms 12%  15,26", "Kort  142,40", "2026-12-01"]
        let items = ReceiptItems.parse(lines: lines)
        XCTAssertEqual(items.map(\.name), ["Mjölk 1l", "Bröd", "Ost Präst"])
        XCTAssertEqual(items.map(\.price), [14.9, 38.0, 89.5])
    }
    func testSavingAndReadingKeepsTheEnglish() {
        let items = [ReceiptItem(name: "Mjölk", price: 14.9, english: "Milk"), ReceiptItem(name: "Bröd", price: 38)]
        XCTAssertEqual(ReceiptItems.decode(ReceiptItems.encode(items)), items)
        XCTAssertTrue(ReceiptItems.decode("").isEmpty)
    }
}
