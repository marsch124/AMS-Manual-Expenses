import XCTest
@testable import ExpenseCore

final class CashCountTests: XCTestCase {
    func testTheSumIsMadeFromThePiecesJoinedAndCleaned() {
        let pieces = [CashPiece(value: 20, count: 2), CashPiece(value: 0.5, count: 3), CashPiece(value: 20, count: 1),
                      CashPiece(value: 5, count: 0), CashPiece(value: -10, count: 1)]
        XCTAssertEqual(CashCount.tidy(pieces), [CashPiece(value: 20, count: 3), CashPiece(value: 0.5, count: 3)])
        XCTAssertEqual(CashCount.total(pieces), 61.5)
        XCTAssertEqual(CashCount.total([]), 0)
        XCTAssertEqual(CashCount.tidy([CashPiece(value: 1e20, count: 1), CashPiece(value: 0.004, count: 2),
                                       CashPiece(value: .nan, count: 1), CashPiece(value: 10, count: 500)]),
                       [CashPiece(value: 10, count: 99)])
        XCTAssertEqual(CashCount.short(85), "85")
        XCTAssertEqual(CashCount.short(12.5), "12.50")
    }

    func testWhatIsLeftIsTheCountMinusLaterCashInTheSameCurrency() {
        let count = Date(timeIntervalSince1970: 1_000)
        let spends = [
            CashCount.Spend(amount: 12.5, currency: "EUR", date: count.addingTimeInterval(60), payment: "Cash"),
            CashCount.Spend(amount: 20, currency: "EUR", date: count.addingTimeInterval(60), payment: "Card"),
            CashCount.Spend(amount: 30, currency: "SEK", date: count.addingTimeInterval(60), payment: "Cash"),
            CashCount.Spend(amount: 7, currency: "EUR", date: count.addingTimeInterval(-60), payment: "Cash"),
        ]
        let r = CashCount.left(counted: 50, currency: "EUR", since: count, spends: spends)
        XCTAssertEqual(r.spent, 12.5)
        XCTAssertEqual(r.left, 37.5)
        XCTAssertEqual(r.share, 0.75)
        XCTAssertEqual(CashCount.left(counted: 50, currency: " eur", since: count, spends: spends).spent, 12.5)
        XCTAssertEqual(CashCount.left(counted: 10, currency: "EUR", since: count, spends: spends).left, 0)
    }

    func testCashOutAddsToWhatIsLeftAndOverspendingIsSeen() {
        XCTAssertEqual(CashCount.afterCashOut(left: 37.5, amount: 100), 137.5)
        XCTAssertEqual(CashCount.afterCashOut(left: 0, amount: 50), 50)
        XCTAssertEqual(CashCount.afterCashOut(left: 20, amount: -5), 20)
        XCTAssertEqual(CashCount.afterCashOut(left: 20, amount: .infinity), 20)
        XCTAssertTrue(CashCount.overspent(counted: 10, spent: 12))
        XCTAssertFalse(CashCount.overspent(counted: 10, spent: 10))
    }
}
