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
}
