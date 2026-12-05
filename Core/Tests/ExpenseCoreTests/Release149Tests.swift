import XCTest
@testable import ExpenseCore

final class Release149Tests: XCTestCase {
    func testLinesParseKeepAndGoIntoTheFile() throws {
        let data = #"{"format":"ams-categories","version":1,"categories":["Fika","Gifts"],"lines":{"Fika":[" Cafés ","Bakery","bakery",""],"Gifts":[]}}"#.data(using: .utf8)!
        let all = StewardCategories.parseLines(data)
        XCTAssertEqual(all, ["Fika": ["Cafés", "Bakery"]])
        XCTAssertEqual(StewardCategories.lines(of: "FIKA", in: all), ["Cafés", "Bakery"])
        XCTAssertEqual(StewardCategories.keptLine("bakery", category: "Fika", in: all), "Bakery")
        XCTAssertEqual(StewardCategories.keptLine("Bakery", category: "Gifts", in: all), "")
        // An older file has no lines.
        XCTAssertEqual(StewardCategories.parseLines(#"{"format":"ams-categories","version":1,"categories":["A"]}"#.data(using: .utf8)!), [:])

        let e = HandoverExpense(createdAt: Date(timeIntervalSince1970: 1_700_000_000), heard: "coffee 45", date: Date(timeIntervalSince1970: 1_700_000_000),
                                title: "Coffee", amount: 45, currency: "SEK", category: "Fika", who: "Anna", line: "Cafés")
        let none = HandoverExpense(createdAt: Date(timeIntervalSince1970: 1_700_000_100), heard: "gift", date: Date(timeIntervalSince1970: 1_700_000_100),
                                   title: "Gift", amount: 99, currency: "SEK", category: "Gifts", who: "Anna")
        let built = StewardHandover.build(year: 2023, month: 11, expenses: [e, none], sentAt: Date())
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: built.data) as? [String: Any])
        let items = try XCTUnwrap(root["items"] as? [[String: Any]])
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.first { $0["title"] as? String == "Coffee" }?["line"] as? String, "Cafés")
        XCTAssertNil(items.first { $0["title"] as? String == "Gift" }?["line"])
    }
}
