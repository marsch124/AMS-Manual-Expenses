import XCTest
@testable import ExpenseCore

/// 1.61: a chosen category with just one line gets that line by itself.
final class Release161Tests: XCTestCase {
    func testAChosenCategoryGivesItsOnlyLine() {
        let all = ["Fika": ["Fika"], "Travel": ["Travel", "Other"]]
        func pick(_ l: String, _ c: String) -> String { StewardCategories.chosenLine(l, category: c, in: all) }
        XCTAssertEqual(pick("", "Fika"), "Fika")
        XCTAssertEqual(pick("Travel", "Fika"), "Fika")   // the line of the category he left
        XCTAssertEqual(pick("", "Travel"), "")           // several: he picks
        XCTAssertEqual(pick("other", "Travel"), "Other")
        XCTAssertEqual(pick("Fika", ""), "")
        XCTAssertEqual(StewardCategories.chosenLine("Fika", category: "Gifts", in: [:]), "")   // no file
    }
}
