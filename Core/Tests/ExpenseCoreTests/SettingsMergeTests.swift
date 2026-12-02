import XCTest
@testable import ExpenseCore

final class SettingsMergeTests: XCTestCase {
    // iCloud empty → send ours (if any); newer in iCloud → take it; same → nothing; ours newer → send.
    func testTheNewestSettingsWin() {
        XCTAssertEqual(SettingsMerge.decide(localStamp: 0, cloudStamp: 0, local: ["a": "1"], cloud: nil), .push)
        XCTAssertEqual(SettingsMerge.decide(localStamp: 0, cloudStamp: 0, local: [:], cloud: nil), .nothing)
        XCTAssertEqual(SettingsMerge.decide(localStamp: 5, cloudStamp: 9, local: ["a": "1"], cloud: ["a": "2"]), .pull)
        XCTAssertEqual(SettingsMerge.decide(localStamp: 5, cloudStamp: 9, local: ["a": "2"], cloud: ["a": "2"]), .nothing)
        XCTAssertEqual(SettingsMerge.decide(localStamp: 9, cloudStamp: 5, local: ["a": "3"], cloud: ["a": "2"]), .push)
    }
}
