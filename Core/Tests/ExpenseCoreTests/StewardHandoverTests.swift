import XCTest
@testable import ExpenseCore

final class StewardHandoverTests: XCTestCase {
    private func at(_ s: String) -> Date {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime]
        return f.date(from: s)!
    }

    func testTheNovemberFileHasOnlyNovemberAndStableIDs() throws {
        let a = HandoverExpense(createdAt: at("2026-11-20T10:00:00Z"), heard: "lunch 95", date: at("2026-11-20T10:00:00Z"),
                                title: "Lunch", amount: 95, currency: "SEK", category: "Food", who: "Anna", tags: ["work", "tax"])
        let b = HandoverExpense(createdAt: at("2026-11-05T08:00:00Z"), heard: "tools 240", date: at("2026-11-05T08:00:00Z"),
                                title: "Tools", amount: 240, currency: "SEK", category: "Home", who: "", hasPhoto: true)
        let other = HandoverExpense(createdAt: at("2026-12-01T08:00:00Z"), heard: "bread", date: at("2026-12-01T08:00:00Z"),
                                    title: "Bread", amount: 30, currency: "SEK", category: "Food", who: "")
        let card = HandoverExpense(createdAt: at("2026-11-07T08:00:00Z"), heard: "taxi 180", date: at("2026-11-07T08:00:00Z"),
                                   title: "Taxi", amount: 180, currency: "SEK", category: "Travel", who: "", paidByCard: true)
        let (data, count) = StewardHandover.build(year: 2026, month: 11, expenses: [a, other, card, b], sentAt: at("2026-12-05T09:12:00Z"))
        XCTAssertEqual(count, 2)
        let root = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        XCTAssertEqual(root["format"] as? String, "ams-handover")
        XCTAssertEqual(root["month"] as? String, "2026-11")
        XCTAssertEqual(root["sentAt"] as? String, "2026-12-05T09:12:00Z")
        let items = root["items"] as! [[String: Any]]
        XCTAssertEqual(items.map { $0["title"] as? String }, ["Tools", "Lunch"])
        XCTAssertEqual(items[0]["amountMinor"] as? Int, 24000)
        XCTAssertEqual(items[0]["hasPhoto"] as? Bool, true)
        XCTAssertEqual(items[0]["date"] as? String, "2026-11-05")
        XCTAssertEqual(items[1]["tags"] as? [String], ["work", "tax"])
        let again = StewardHandover.build(year: 2026, month: 11, expenses: [b, a], sentAt: at("2026-12-06T00:00:00Z"))
        let items2 = try (JSONSerialization.jsonObject(with: again.data) as! [String: Any])["items"] as! [[String: Any]]
        XCTAssertEqual(items.map { $0["id"] as? String }, items2.map { $0["id"] as? String })
        XCTAssertEqual(StewardHandover.fileName(year: 2026, month: 11), "AMS Manual Expenses 2026-11.json")
    }
}
