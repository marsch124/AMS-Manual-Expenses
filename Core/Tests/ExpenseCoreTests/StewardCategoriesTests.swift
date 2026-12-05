import XCTest
@testable import ExpenseCore

final class StewardCategoriesTests: XCTestCase {
    private func json(_ s: String) -> Data { s.data(using: .utf8)! }

    func testParseKeepsOrderAndCleansNames() {
        let d = json(#"{"format":"ams-categories","version":1,"categories":[" Fika ","Gifts","","fika","Food & Daily Living"]}"#)
        XCTAssertEqual(StewardCategories.parse(d), ["Fika", "Gifts", "Food & Daily Living"])
    }

    func testParseRefusesWrongFormatVersionOrEmpty() {
        XCTAssertNil(StewardCategories.parse(json(#"{"format":"other","version":1,"categories":["A"]}"#)))
        XCTAssertNil(StewardCategories.parse(json(#"{"format":"ams-categories","version":2,"categories":["A"]}"#)))
        XCTAssertNil(StewardCategories.parse(json(#"{"format":"ams-categories","version":1,"categories":[" "]}"#)))
        XCTAssertNil(StewardCategories.parse(json("not json")))
    }

    func testPlanSuggestsSameNameAliasOrNone() {
        let steward = ["Fika", "Gifts", "Café Extra", "Home"]
        let old = StewardCategories.plan(current: ["Café", "Coffee", "HOME", "Gifts", "Other", "Unused"], steward: steward,
                                         inUse: ["Café": 5, "Coffee": 2, "HOME": 3, "Gifts": 1, "Other": 4])
        XCTAssertEqual(old, [
            .init(name: "Café", count: 5, suggested: "Fika"),
            .init(name: "Coffee", count: 2, suggested: "Fika"),
            .init(name: "HOME", count: 3, suggested: "Home"),
            .init(name: "Other", count: 4, suggested: nil),
        ])
    }

    func testPlanHasNoAliasWithoutFikaAndSeesNamesOutsideTheList() {
        let old = StewardCategories.plan(current: ["Café"], steward: ["Gifts"], inUse: ["Café": 1, "Old one": 2])
        XCTAssertEqual(old.map(\.suggested), [nil, nil])
        XCTAssertEqual(old.map(\.name), ["Café", "Old one"])
        XCTAssertTrue(StewardCategories.differs(current: ["A", "B"], steward: ["B", "A"]))
        XCTAssertFalse(StewardCategories.differs(current: ["A"], steward: ["A"]))
    }
}
