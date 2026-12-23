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
        let (data, count, cards) = StewardHandover.build(year: 2026, month: 11, expenses: [a, other, card, b], sentAt: at("2026-12-05T09:12:00Z"))
        XCTAssertEqual(count, 3)
        XCTAssertEqual(cards, 1)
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
        // 1.58: paid by card stands apart, so an older Steward can never read it as cash.
        let paid = root["cardItems"] as! [[String: Any]]
        XCTAssertEqual(paid.map { $0["title"] as? String }, ["Taxi"])
        XCTAssertEqual(paid[0]["payment"] as? String, "card")
        XCTAssertNil(items[0]["payment"])
        let again = StewardHandover.build(year: 2026, month: 11, expenses: [b, a], sentAt: at("2026-12-06T00:00:00Z"))
        let items2 = try (JSONSerialization.jsonObject(with: again.data) as! [String: Any])["items"] as! [[String: Any]]
        XCTAssertEqual(items.map { $0["id"] as? String }, items2.map { $0["id"] as? String })
        XCTAssertEqual(StewardHandover.fileName(year: 2026, month: 11), "AMS Manual Expenses 2026-11.json")
    }

    /// 1.59: his Notes go along, for cash and for card.
    func testNotesGoAlong() throws {
        func e(_ title: String, card: Bool) -> HandoverExpense {
            HandoverExpense(createdAt: at("2026-11-07T08:00:00Z"), heard: title, date: at("2026-11-07T08:00:00Z"), title: title, amount: 50,
                            currency: "SEK", category: "Food", who: "AMS", note: "With \(title)\nby the sea", paidByCard: card)
        }
        let built = StewardHandover.build(year: 2026, month: 11, expenses: [e("cake", card: false), e("tea", card: true)], sentAt: at("2026-12-05T09:12:00Z"))
        let root = try JSONSerialization.jsonObject(with: built.data) as! [String: Any]
        XCTAssertEqual((root["items"] as! [[String: Any]])[0]["note"] as? String, "With cake\nby the sea")
        XCTAssertEqual((root["cardItems"] as! [[String: Any]])[0]["note"] as? String, "With tea\nby the sea")
    }

    /// 1.58: a month with only card-paid entries is a file too; its place goes along; no card entry = no key at all.
    func testAMonthOfOnlyCardEntries() throws {
        var e = HandoverExpense(createdAt: at("2026-11-07T08:00:00Z"), heard: "shoes", date: at("2026-11-07T08:00:00Z"),
                                title: "Shoes", amount: 50, currency: "EUR", category: "Sport", who: "", sek: 550, paidByCard: true)
        e.shop = " Sample Sports "
        e.photos = [HandoverPhoto(file: "a.jpg", kind: .receipt)]
        let built = StewardHandover.build(year: 2026, month: 11, expenses: [e], sentAt: at("2026-12-05T09:12:00Z"))
        XCTAssertEqual(built.count, 1); XCTAssertEqual(built.cards, 1)
        let root = try JSONSerialization.jsonObject(with: built.data) as! [String: Any]
        XCTAssertEqual((root["items"] as! [Any]).count, 0)
        let item = (root["cardItems"] as! [[String: Any]])[0]
        XCTAssertEqual(item["shop"] as? String, "Sample Sports")
        XCTAssertEqual(item["sekMinor"] as? Int, 55000)
        XCTAssertEqual((item["photos"] as! [[String: String]])[0]["kind"], "receipt")
        XCTAssertEqual(StewardHandover.sentLine(entries: 1, cards: 1, receipts: 1, keepsakes: 0, incomplete: 0, month: "November"),
                       "Sent 1 entry (1 paid by card) and 1 receipt for November to Steward")
        e.paidByCard = false
        let cash = StewardHandover.build(year: 2026, month: 11, expenses: [e], sentAt: at("2026-12-05T09:12:00Z"))
        XCTAssertNil((try JSONSerialization.jsonObject(with: cash.data) as! [String: Any])["cardItems"])
    }
}
