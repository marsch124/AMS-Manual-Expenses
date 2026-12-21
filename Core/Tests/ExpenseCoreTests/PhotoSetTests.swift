import ExpenseCore
import XCTest

/// 1.56: receipts and keepsakes, several of each, stored so old expenses need no change.
final class PhotoSetTests: XCTestCase {
    private func shot(_ byte: UInt8) -> Shot { Shot(photo: Data([byte]), thumb: Data([byte, byte])) }

    func testAnOldSinglePhotoIsAReceiptAndRoundTrips() {
        let old = PhotoSet(first: Data([1]), firstThumb: Data([2]), more: nil)
        XCTAssertEqual(old.receipts.count, 1)
        XCTAssertTrue(old.keepsakes.isEmpty)
        let s = old.stored
        XCTAssertEqual(s.first, Data([1]))
        XCTAssertNil(s.more)
        XCTAssertNil(s.keepsakeThumb)
    }

    func testSeveralOfEachSurviveTheExpenseFieldsAndMoving() {
        var set = PhotoSet()
        set.add(shot(1), as: .receipt)
        set.add(shot(2), as: .receipt)
        set.add(shot(3), as: .keepsake)
        let s = set.stored
        XCTAssertEqual(s.first, Data([1]))
        XCTAssertEqual(s.keepsakeThumb, Data([3, 3]))
        let back = PhotoSet(first: s.first, firstThumb: s.firstThumb, more: s.more)
        XCTAssertEqual(back.receipts.map(\.photo), set.receipts.map(\.photo))
        XCTAssertEqual(back.keepsakes.map(\.photo), set.keepsakes.map(\.photo))

        var moved = back
        moved.move(back.receipts[0].id, to: .keepsake)
        XCTAssertEqual(moved.receipts.map(\.photo), [Data([2])])
        XCTAssertEqual(moved.keepsakes.map(\.photo), [Data([3]), Data([1])])
        XCTAssertEqual(moved.stored.first, Data([2]))   // the next receipt moves into the old field
        moved.remove(moved.keepsakes[0].id)
        XCTAssertEqual(moved.count, 2)

        // Keepsakes only: no receipt in the old field, the row still has a small picture.
        let onlyKeepsake = PhotoSet(keepsakes: [shot(9)]).stored
        XCTAssertNil(onlyKeepsake.first)
        XCTAssertEqual(onlyKeepsake.keepsakeThumb, Data([9, 9]))
    }
}
