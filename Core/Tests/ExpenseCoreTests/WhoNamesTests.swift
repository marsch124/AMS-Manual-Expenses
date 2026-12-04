import XCTest
@testable import ExpenseCore

final class WhoNamesTests: XCTestCase {
    func testTheNamesAreFixed() {
        XCTAssertEqual(WhoNames.fixed, ["Martin", "AMS", "Anna"])
    }
    func testOldPlacesMoveToTheFixedNamesAndOthersStay() {
        let map = WhoNames.migration(oldNames: ["Me", "Work", "Partner"])
        XCTAssertEqual(map, ["Me": "Martin", "Work": "AMS", "Partner": "Anna"])
        XCTAssertNil(map["Others"], "Others is never guessed")
        XCTAssertEqual(WhoNames.migration(oldNames: ["Martin", "AMS", "Anna"]), [:], "nothing to do twice")
    }
    func testASwapIsRead()  {
        XCTAssertEqual(WhoNames.migration(oldNames: ["Anna", "Martin", "AMS"]), ["Anna": "Martin", "Martin": "AMS", "AMS": "Anna"])
    }
}
