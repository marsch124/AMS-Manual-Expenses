import XCTest
@testable import ExpenseCore

/// 1.60: a copied expense takes a line Steward has today.
final class Release160Tests: XCTestCase {
    func testACopiedLineFitsStewardsList() {
        let all = ["Fika": ["Fika"], "Travel": ["Travel", "Other"]]
        func fit(_ l: String, _ c: String) -> String { StewardCategories.fittedLine(l, category: c, in: all) }
        XCTAssertEqual(fit("other", "Travel"), "Other")            // still there, in Steward's spelling
        XCTAssertEqual(fit("Old cafés", "Fika"), "Fika")           // gone, one line only: that one
        XCTAssertEqual(fit("", "Fika"), "Fika")
        XCTAssertEqual(fit("Hotels", "Travel"), "")                // gone, several: he picks
        XCTAssertEqual(fit("Hotels", "Unknown"), "")
        XCTAssertEqual(StewardCategories.fittedLine("Hotels", category: "Travel", in: [:]), "Hotels")  // no file: unchanged
        XCTAssertEqual(PictureMode.parse(["-pictures", "-show", "edit"]).screen, .edit)
    }
}
