import XCTest
@testable import ExpenseCore

final class StewardPhotosTests: XCTestCase {
    private func shot(_ s: String) -> Shot { Shot(photo: Data(s.utf8), thumb: nil) }

    func testAPhotoKeepsItsNameAndReceiptsComeFirst() {
        let id = String(repeating: "a", count: 32)
        XCTAssertEqual(StewardHandover.photoName(id: id, photo: Data("abc".utf8)), "\(id)-ba7816bf8f01cfea.jpg")
        let set = PhotoSet(receipts: [shot("r1"), shot("r2"), shot("r1")], keepsakes: [shot("k1")])
        let photos = StewardHandover.photos(of: set, id: id)
        XCTAssertEqual(photos.map(\.entry.kind), [.receipt, .receipt, .keepsake])
        XCTAssertEqual(photos.map(\.data), ["r1", "r2", "k1"].map { Data($0.utf8) })
        XCTAssertTrue(photos.allSatisfy { StewardHandover.isPhotoName($0.entry.file) })
    }

    func testThePhotosKeyIsThereOnlyWithPhotos() throws {
        let day = Date(timeIntervalSince1970: 1_794_000_000)   // November 2026
        var with = HandoverExpense(createdAt: day, heard: "tea 20", date: day, title: "Tea", amount: 20,
                                   currency: "SEK", category: "Food", who: "", hasPhoto: true)
        with.photos = [HandoverPhoto(file: "k.jpg", kind: .keepsake), HandoverPhoto(file: "r.jpg", kind: .receipt)]
        let without = HandoverExpense(createdAt: day, heard: "pen 10", date: day, title: "Pen", amount: 10,
                                      currency: "SEK", category: "Home", who: "")
        let data = StewardHandover.build(year: 2026, month: 11, expenses: [with, without], sentAt: day).data
        let items = try (JSONSerialization.jsonObject(with: data) as! [String: Any])["items"] as! [[String: Any]]
        XCTAssertNil(items[0]["photos"])
        XCTAssertEqual(items[1]["photos"] as? [[String: String]],
                       [["file": "r.jpg", "kind": "receipt"], ["file": "k.jpg", "kind": "keepsake"]])
    }

    func testCleaningOnlyTouchesOurOwnNames() {
        let ours = String(repeating: "0", count: 32) + "-" + String(repeating: "f", count: 16) + ".jpg"
        let kept = String(repeating: "1", count: 32) + "-" + String(repeating: "e", count: 16) + ".jpg"
        let others = ["holiday.jpg", "." + ours + ".icloud", ours + ".png", "copy of " + ours,
                      ours.replacingOccurrences(of: ".jpg", with: " 2.jpg")]
        XCTAssertEqual(StewardHandover.stalePhotos(inFolder: others + [ours, kept], keeping: [kept]), [ours])
        XCTAssertEqual(StewardHandover.photosFolderName(year: 2026, month: 11), "AMS Manual Expenses 2026-11 photos")
    }

    func testTheSentLine() {
        XCTAssertEqual(StewardHandover.sentLine(entries: 12, receipts: 5, keepsakes: 2, incomplete: 0, month: "November"),
                       "Sent 12 entries, 5 receipts and 2 photos for November to Steward")
        XCTAssertEqual(StewardHandover.sentLine(entries: 1, receipts: 0, keepsakes: 0, incomplete: 1, month: "November"),
                       "Sent 1 entry for November to Steward. Not every photo could be sent for 1 entry. Send again to try once more.")
    }
}
