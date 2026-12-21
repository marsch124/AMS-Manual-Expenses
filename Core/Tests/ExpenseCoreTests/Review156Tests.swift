import ExpenseCore
import XCTest

/// 1.56 review fixes: photos written only when changed, an unreadable field kept, at most 12 photos,
/// the wallet's earliest start, and the wallet in the backup file.
final class Review156Tests: XCTestCase {
    func testPhotoRulesAndBackupWallet() {
        let a = PhotoSet(first: Data([1]), firstThumb: nil, more: nil)
        let b = PhotoSet(first: Data([1]), firstThumb: nil, more: nil)
        XCTAssertTrue(a.samePhotos(as: b))            // new ids, same photos

        let broken = PhotoSet(first: nil, firstThumb: nil, more: Data("not json".utf8))
        XCTAssertEqual(broken.stored.more, Data("not json".utf8))

        var full = PhotoSet()
        for i in 0..<PhotoSet.limit { XCTAssertTrue(full.add(Shot(photo: Data([UInt8(i)]), thumb: nil), as: .keepsake)) }
        XCTAssertFalse(full.add(Shot(photo: Data([99]), thumb: nil), as: .receipt))

        let t = Date(timeIntervalSince1970: 1_800_000_000)
        let moves = [CashMove(kind: .count, amount: 10, currency: "SEK", date: t),
                     CashMove(kind: .add, amount: 5, currency: "EUR", date: t.addingTimeInterval(-100))]
        XCTAssertEqual(CashLedger.earliestStart(moves), t.addingTimeInterval(-100.001))

        let c = BackupCashEvent(kind: "add", amount: 500, currency: "SEK", date: t, source: "Cash machine")
        let file = BackupFile(savedAt: t, expenses: [], cashEvents: [c, c])
        let back = try! Backup.decode(try! Backup.encode(file))
        XCTAssertEqual(back.format, 2)
        XCTAssertEqual(Backup.missingCash(in: back, existingKeys: []).count, 1)
        XCTAssertEqual(Backup.missingCash(in: back, existingKeys: [c.key]).count, 0)
    }
}
