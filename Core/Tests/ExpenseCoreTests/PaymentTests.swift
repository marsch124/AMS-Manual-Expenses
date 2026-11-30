import XCTest
@testable import ExpenseCore

final class PaymentTests: XCTestCase {
    func testOldExpensesAndNewOnesAreCashUnlessCard() {
        XCTAssertEqual(Payment.initial, .cash)
        XCTAssertEqual(Payment(stored: ""), .cash)
        XCTAssertEqual(Payment(stored: "Cash"), .cash)
        XCTAssertEqual(Payment(stored: "Card"), .card)
        XCTAssertEqual(Payment(stored: " card "), .card)
    }
}
