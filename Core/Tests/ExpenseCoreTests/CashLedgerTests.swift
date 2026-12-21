import ExpenseCore
import XCTest

/// 1.56: wallets per currency, Add cash, missing cash, low cash, cash months.
final class CashLedgerTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    private func at(_ minutes: Double) -> Date { t0.addingTimeInterval(minutes * 60) }
    private func cash(_ a: Double, _ c: String, _ m: Double) -> CashCount.Spend {
        CashCount.Spend(amount: a, currency: c, date: at(m), payment: "Cash")
    }

    func testCountAddSpendAndTwoWallets() {
        let moves = [CashMove(kind: .count, amount: 640, currency: "SEK", date: at(0)),
                     CashMove(kind: .add, amount: 500, currency: "SEK", date: at(10), source: "Cash machine"),
                     CashMove(kind: .add, amount: 50, currency: "EUR", date: at(20), source: "Hotel stash")]
        let spends = [cash(45, "SEK", 5), cash(12.5, "EUR", 30), cash(99, "SEK", -5),
                      CashCount.Spend(amount: 80, currency: "SEK", date: at(6), payment: "Card")]
        let sek = CashLedger.wallet("sek", moves: moves, spends: spends)!
        XCTAssertEqual(sek.left, 1095)          // 640 + 500 − 45; card and before the count do not count
        XCTAssertEqual(sek.filled, 1095)
        let eur = CashLedger.wallet("EUR", moves: moves, spends: spends)!
        XCTAssertEqual(eur.left, 37.5)          // added without a count: starts from 0
        XCTAssertNil(eur.countedAt)
        XCTAssertEqual(CashLedger.currencies(moves), ["EUR", "SEK"])
        XCTAssertEqual(CashLedger.shown(moves, preferring: "SEK"), "SEK")
        XCTAssertEqual(CashLedger.shown(moves, preferring: "USD"), "EUR")
        XCTAssertNil(CashLedger.wallet("USD", moves: moves, spends: spends))
    }

    func testMissingCashLowLevelAndOverspent() {
        let moves = [CashMove(kind: .count, amount: 640, currency: "SEK", date: at(0))]
        let spends = [cash(45, "SEK", 5)]
        let c = CashLedger.check(counted: 540, currency: "SEK", moves: moves, spends: spends, at: at(60))!
        XCTAssertEqual(c.expected, 595)
        XCTAssertEqual(c.missing, 55)
        XCTAssertTrue(CashLedger.worthSaying(c.missing))
        XCTAssertFalse(CashLedger.worthSaying(0.5))

        let w = CashLedger.wallet("SEK", moves: moves, spends: spends)!
        XCTAssertTrue(CashLedger.isLow(w, level: 600))
        XCTAssertFalse(CashLedger.isLow(w, level: 200))
        let over = CashLedger.wallet("SEK", moves: moves, spends: [cash(700, "SEK", 5)])!
        XCTAssertTrue(over.overspent)
        XCTAssertEqual(over.left, 0)
        XCTAssertFalse(CashLedger.isLow(over, level: 200))   // overspent says "Count", not low
        // As in 1.55: cash added after overspending starts the wallet clean.
        let refilled = CashLedger.wallet("SEK", moves: moves + [CashMove(kind: .add, amount: 100, currency: "SEK", date: at(9))],
                                         spends: [cash(700, "SEK", 5)])!
        XCTAssertEqual(refilled.left, 100)
        XCTAssertFalse(refilled.overspent)

        let levels = CashLedger.levels("SEK=200;eur=20;bad;X=0")
        XCTAssertEqual(levels, ["SEK": 200, "EUR": 20])
        XCTAssertEqual(CashLedger.levelsText(levels), "EUR=20;SEK=200")
    }

    func testCashMonths() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 21))!
        let nov = cal.date(from: DateComponents(year: 2026, month: 11, day: 3))!
        let moves = [CashMove(kind: .add, amount: 500, currency: "SEK", date: now, source: "Cash machine"),
                     CashMove(kind: .add, amount: 50, currency: "EUR", date: now, source: "Hotel stash"),
                     CashMove(kind: .count, amount: 10, currency: "SEK", date: now)]
        let m = CashLedger.months(cashKronor: [(now, 100), (now, 20.5), (nov, 7)], moves: moves, now: now, calendar: cal)
        XCTAssertEqual(m.count, 6)
        XCTAssertEqual(m[0].spentKronor, 120.5)
        XCTAssertEqual(m[0].adds, 2)
        XCTAssertEqual(m[0].bySource, ["Cash machine": 1, "Hotel stash": 1])
        XCTAssertEqual(m[1].spentKronor, 7)
    }
}
