import XCTest

/// UI tests — every control is found by its accessibilityIdentifier, never by its words
/// (the owner's standing rule, 16 Sep 2026). Two to start with; each release that touches a
/// flow adds the test for that flow, seen to fail once before it is trusted.
final class AMSExpensesUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += extra
        // -uiTesting: an empty store in memory and no location question. The rest fix what
        // the screens depend on: English, an English number format, SEK as the currency.
        app.launchArguments += ["-uiTesting",
                                "-manualCurrency", "SEK",
                                "-dictationLanguage", "en-US",
                                "-AppleLanguages", "(en)",
                                "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    /// Runs first (tests run in name order). A cold simulator may fumble the first launch of a
    /// run — on GitHub on 22 Oct 2026 it timed out — so that fumble is absorbed here, not
    /// counted against a real test. The same as AMS Packing's.
    func testAAAWarmsUpTheSimulator() {
        XCTExpectFailure("a cold simulator may fumble its first launch", options: .nonStrict()) {
            let app = launch()
            _ = app.buttons["home-settings"].waitForExistence(timeout: 120)
            app.terminate()
        }
    }

    /// Settings shows the version and the build, and What's new starts with exactly this version —
    /// a release that forgets its What's new entry goes red here.
    func testTheVersionHasItsWhatsNew() {
        let app = launch()
        tapBottom(app, "home-settings")

        let version = app.staticTexts["settings-version"]
        XCTAssertTrue(version.waitForExistence(timeout: 10), "Settings shows no version")
        let text = version.label
        XCTAssertNotNil(text.range(of: #"^\d+\.\d+(\.\d+)? \(\d+\)$"#, options: .regularExpression),
                        "the version reads '\(text)', not 'version (build)'")
        let marketing = String(text.split(separator: " ")[0])

        app.buttons["settings-whatsnew"].tap()
        let top = app.staticTexts["whatsnew-0-version"]
        XCTAssertTrue(top.waitForExistence(timeout: 10), "What's new is empty")
        XCTAssertEqual(top.label, marketing, "What's new starts at \(top.label) but the app is \(marketing)")
    }

    /// 1.53: the wallet counts the cash in a photo (a fixed answer in tests: 2 × 20, 1 × 5, 3 × 1 = 48),
    /// Save puts the sum inside the wallet on the top line. 1.56: a tap opens the wallet page.
    func testTheWalletCountsCash() {
        let app = launch()
        let wallet = app.buttons["home-cash"]
        XCTAssertTrue(wallet.waitForExistence(timeout: 10), "no wallet on the top line")
        wallet.tap()
        XCTAssertTrue(app.descendants(matching: .any)["wallet-empty"].waitForExistence(timeout: 10), "the wallet page did not open empty")
        app.buttons["wallet-count"].tap()
        let total = app.staticTexts["cash-total"]
        XCTAssertTrue(total.waitForExistence(timeout: 15), "the count shows no sum")
        XCTAssertTrue(total.label.hasPrefix("48"), "the sum reads '\(total.label)', not 48")
        app.buttons["cash-save"].tap()
        XCTAssertTrue(wallet.waitForExistence(timeout: 5))
        expectation(for: NSPredicate(format: "label CONTAINS '48'"), evaluatedWith: wallet)
        waitForExpectations(timeout: 10)

        // 1.54: a cash expense logged after the count comes off what is left.
        let field = app.textFields["home-type-field"]
        field.tap()
        field.typeText("Coffee 8")
        app.buttons["home-type-go"].tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10))
        app.buttons["entry-save"].tap()
        expectation(for: NSPredicate(format: "label CONTAINS 'left: 40'"), evaluatedWith: wallet)
        waitForExpectations(timeout: 10)

        // 1.55: spending more than is left turns the wallet orange ("Count").
        field.tap()
        field.typeText("Lunch 50")
        app.buttons["home-type-go"].tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10))
        app.buttons["entry-save"].tap()
        expectation(for: NSPredicate(format: "label BEGINSWITH 'More cash spent'"), evaluatedWith: wallet)
        waitForExpectations(timeout: 10)

        // 1.56: Add cash from the hold menu starts the wallet again from the amount.
        wallet.press(forDuration: 1.2)
        let add = app.buttons["home-cash-out"]
        XCTAssertTrue(add.waitForExistence(timeout: 5), "no Add cash in the hold menu")
        add.tap()
        let amount = app.textFields["cashout-amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 5), "the Add cash page did not open")
        amount.tap()
        amount.typeText("100")
        app.buttons["cashout-add"].tap()
        expectation(for: NSPredicate(format: "label CONTAINS 'left: 100'"), evaluatedWith: wallet)
        waitForExpectations(timeout: 10)

        // 1.56: counting 48 where 100 was expected says what is missing and offers to log it.
        wallet.tap()
        let count = app.buttons["wallet-count"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["wallet-event-0"].exists, "the Add cash is not in the history")
        count.tap()
        XCTAssertTrue(app.buttons["cash-save"].waitForExistence(timeout: 15))
        app.buttons["cash-save"].tap()
        let log = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Log 52'")).firstMatch
        XCTAssertTrue(log.waitForExistence(timeout: 10), "no missing-cash message after the count")
        log.tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10), "logging the missing cash opened no expense")
        app.buttons["entry-save"].tap()
        expectation(for: NSPredicate(format: "label CONTAINS 'left: 48'"), evaluatedWith: wallet)
        waitForExpectations(timeout: 10)

        // 1.56: Pay cash on the wallet page opens a new expense.
        wallet.tap()
        let pay = app.buttons["wallet-pay"]
        XCTAssertTrue(pay.waitForExistence(timeout: 10))
        pay.tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10), "Pay cash opened no expense")
        app.buttons["entry-cancel"].tap()
    }

    /// A typed sentence opens for checking, read the right way, and Save puts it in today's list.
    func testATypedExpenseIsCheckedAndSaved() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["today-empty"].waitForExistence(timeout: 10), "today's list is not empty at the start")
        XCTAssertFalse(app.staticTexts["home-status"].exists, "1.4: no hint under the microphone while idle")

        let field = app.textFields["home-type-field"]
        field.tap()
        field.typeText("Taxi 12 euros 50")
        app.buttons["home-type-go"].tap()

        let title = app.textFields["entry-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), "the check sheet did not open")
        XCTAssertEqual(title.value as? String, "Taxi")
        XCTAssertEqual(app.textFields["entry-amount"].value as? String, "12.50")
        app.buttons["entry-save"].tap()

        XCTAssertTrue(app.buttons["expense-row-0"].waitForExistence(timeout: 10), "the expense is not in today's list")
        XCTAssertFalse(app.staticTexts["today-empty"].exists, "the list still says it is empty")
        // Wait for the total to be drawn — never snatch a number. Since 1.2 it is in kronor:
        // the UI tests' euro is always 10 kronor, so 12.50 euros make 125.
        let total = app.staticTexts["today-total"]
        expectation(for: NSPredicate(format: "label CONTAINS '125'"), evaluatedWith: total)
        waitForExpectations(timeout: 10)
    }

    /// 1.9: Save shows "Saved"; the Today card counts; an amount in euros has its kronor under it;
    /// "Same again" (swipe right) opens the same expense for checking, now.
    func testTheTodayCardAndSameAgain() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Taxi 12 euros 50")
        app.buttons["home-type-go"].tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10))
        app.buttons["entry-save"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["home-saved"].firstMatch.waitForExistence(timeout: 5),
                      "no Saved check mark")

        let count = app.staticTexts["today-count"]
        XCTAssertTrue(count.waitForExistence(timeout: 10), "no Today card")
        XCTAssertEqual(count.label, "1 expense")
        let row = app.buttons["expense-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        // The UI tests' euro is 10 kronor: 12.50 euros show "≈ SEK 125" under them.
        expectation(for: NSPredicate(format: "label CONTAINS '≈' AND label CONTAINS '125'"), evaluatedWith: row)
        waitForExpectations(timeout: 10)

        // Same again from the expense's check sheet (the swipe to the right does the same; GitHub's
        // simulator does not show swipe buttons reliably, so the test uses the sheet).
        row.tap()
        let again = app.buttons["entry-same-again"]
        reveal(app, again)
        again.tap()
        let title = app.textFields["entry-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), "Same again did not open the check sheet")
        XCTAssertEqual(title.value as? String, "Taxi")
        XCTAssertEqual(app.textFields["entry-amount"].value as? String, "12.50")
        app.buttons["entry-save"].tap()
        expectation(for: NSPredicate(format: "label == '2 expenses'"), evaluatedWith: count)
        waitForExpectations(timeout: 10)
    }

    /// 1.10 (his pick B): the Today card shows this week as bars, with today's in it; 1.11: and no week sum.
    func testTheTodayCardShowsTheWeek() {
        let app = launch()
        add(app, "Taxi 12 euros 50")
        let bars = app.descendants(matching: .any)["today-week-bars"].firstMatch
        XCTAssertTrue(bars.waitForExistence(timeout: 10), "no week bars on the Today card")
        // Seven days, and today's 125 kronor (the UI tests' euro is 10 kronor) among them.
        let value = bars.value as? String ?? ""
        XCTAssertEqual(value.components(separatedBy: ", ").count, 7, "the bars read '\(value)'")
        XCTAssertTrue(value.contains("125"), "today is not in the bars: '\(value)'")
        // 1.11 (his ask): no This week sum under the card.
        XCTAssertFalse(app.staticTexts["today-week-total"].exists, "the This week line is still there")
    }

    /// 1.9: Settings › Categories: tap a category's icon and pick another; it is kept.
    func testACategoryIconCanBeChanged() {
        let app = launch()
        tapBottom(app, "home-settings")
        app.buttons["settings-categories"].tap()
        let icon = app.buttons["categories-icon-0"]
        XCTAssertTrue(icon.waitForExistence(timeout: 10), "the categories have no icons")
        XCTAssertEqual(icon.value as? String, "cup.and.saucer.fill", "Café does not start with the cup")
        icon.tap()
        let gift = app.buttons["icon-choice-12"]
        XCTAssertTrue(gift.waitForExistence(timeout: 10), "the icons to choose from did not open")
        gift.tap()
        expectation(for: NSPredicate(format: "value == 'gift.fill'"), evaluatedWith: icon)
        waitForExpectations(timeout: 10)
    }

    /// 1.53 moved Map/Statistics/Settings to a bottom bar; the open keyboard covers it, so close the keyboard first.
    private func tapBottom(_ app: XCUIApplication, _ id: String) {
        let button = app.buttons[id]
        XCTAssertTrue(button.waitForExistence(timeout: 10), "no \(id) button")
        if app.keyboards.count > 0 {
            for key in ["Done", "Return", "return"] where app.keyboards.buttons[key].exists {
                app.keyboards.buttons[key].tap()
                break
            }
        }
        button.tap()
    }

    /// A short drag from low on the screen: it scrolls (or first raises a half-high sheet) without
    /// flinging, and does not start on a map at the top, which would move the map instead.
    private func scrollUpALittle(_ app: XCUIApplication) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.1)
    }

    private func add(_ app: XCUIApplication, _ sentence: String) {
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(sentence)
        app.buttons["home-type-go"].tap()
        let save = app.buttons["entry-save"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "the check sheet did not open for '\(sentence)'")
        save.tap()
        XCTAssertTrue(app.textFields["home-type-field"].waitForExistence(timeout: 10))
    }

    /// 1.62 (his pick): after saving a typed expense the keyboard stays away, so Map, Statistics and
    /// Settings at the bottom can be tapped at once. Before, it came back within a second.
    func testTheKeyboardStaysAwayAfterSavingATypedExpense() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Coffee 45 kronor")
        XCTAssertEqual(app.keyboards.count, 1, "typing shows the keyboard")
        app.buttons["home-type-go"].tap()
        let save = app.buttons["entry-save"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "the check sheet did not open")
        save.tap()
        let statistics = app.buttons["home-statistics"]
        XCTAssertTrue(statistics.waitForExistence(timeout: 10))
        // The old keyboard was back after about a second: look after three.
        sleep(3)
        XCTAssertEqual(app.keyboards.count, 0, "the keyboard came back after Save")
        XCTAssertTrue(statistics.isHittable, "Statistics is covered after Save")
        // A tap on the field brings the keyboard back.
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "a tap on the field did not bring the keyboard back")
        // Cancel is as before: the keyboard is there again, to type the sentence anew.
        field.typeText("Tea 30 kronor")
        app.buttons["home-type-go"].tap()
        let cancel = app.buttons["entry-cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 10), "the check sheet did not open the second time")
        cancel.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "after Cancel the keyboard did not come back")
    }

    /// 1.3: a category chosen on the check sheet is what Statistics › By category counts.
    func testACategoryChosenAtEntryIsCountedByCategory() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Coffee 45 kronor")
        app.buttons["home-type-go"].tap()

        let category = app.buttons["entry-category"]
        XCTAssertTrue(category.waitForExistence(timeout: 10), "the check sheet has no category")
        category.tap()
        // Not the first one: since 1.4 that is Café, where a new expense already starts.
        let first = app.buttons["category-choice-1"]
        XCTAssertTrue(first.waitForExistence(timeout: 10), "the category list did not open")
        let chosen = first.label
        first.tap()
        let value = app.staticTexts["entry-category-value"]
        XCTAssertTrue(value.waitForExistence(timeout: 10))
        XCTAssertEqual(value.label, chosen, "the check sheet does not show the chosen category")
        app.buttons["entry-save"].tap()

        XCTAssertTrue(app.buttons["home-statistics"].waitForExistence(timeout: 10))
        tapBottom(app, "home-statistics")
        let row = app.buttons["stats-category-0"]
        // 1.41: "Your year" added a line above, so on a small screen By category starts below the fold.
        XCTAssertTrue(app.staticTexts["stats-week-total"].waitForExistence(timeout: 10), "Statistics did not open")
        // Short drags: a full swipe can fling the row past the screen, and the list then forgets it.
        for _ in 0..<8 where !row.exists {
            scrollUpALittle(app)
            _ = row.waitForExistence(timeout: 1)
        }
        XCTAssertTrue(row.waitForExistence(timeout: 10), "By category is empty")
        XCTAssertTrue(row.label.contains(chosen), "the first category reads '\(row.label)', not \(chosen)")
        XCTAssertTrue(row.label.contains("45"), "the category's total reads '\(row.label)'")
        // 1.9: and the span is drawn as a ring above the list.
        for _ in 0..<4 where !app.descendants(matching: .any)["stats-category-ring"].firstMatch.exists { app.swipeDown() }
        XCTAssertTrue(app.descendants(matching: .any)["stats-category-ring"].firstMatch.exists, "no ring chart")
    }

    /// 1.61 (his ask): the top line has the town, the wallet and the currency — no clock and no date.
    func testTheTopLineHasTheTownAndNoDate() {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingPlace", "Santa Cruz de Tenerife, Spain",
                                "-manualCurrency", "SEK", "-dictationLanguage", "en-US",
                                "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let place = app.staticTexts["home-place"]
        XCTAssertTrue(place.waitForExistence(timeout: 10), "the main screen shows no place")
        XCTAssertEqual(place.label, "Santa Cruz de Tenerife")
        XCTAssertTrue(app.buttons["home-currency"].exists, "the main screen has no currency button")
        XCTAssertTrue(app.buttons["home-cash"].exists, "the main screen has no wallet")
        XCTAssertFalse(app.staticTexts["home-date"].exists, "the date is still on the top line")
    }

    /// 1.6 (his ask): a new expense is for the first name; choosing the second is kept when it is saved.
    /// (1.31: the four people are buttons on the check sheet itself.)
    func testTheConsumerStartsAsTheFirstNameAndIsKept() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Paper 89 kronor")
        app.buttons["home-type-go"].tap()

        let first = app.buttons["consumer-choice-0"]
        reveal(app, first)
        XCTAssertEqual(first.value as? String, "Chosen", "a new expense is not for the first name")
        let second = app.buttons["consumer-choice-1"]
        second.tap()
        XCTAssertEqual(second.value as? String, "Chosen")
        app.buttons["entry-save"].tap()

        // Open it again: the choice was saved, not just shown.
        let row = app.buttons["expense-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        let saved = app.buttons["consumer-choice-1"]
        reveal(app, saved)
        XCTAssertEqual(saved.value as? String, "Chosen", "the second name was not kept")
    }

    /// 1.36 (his ask): a new expense is paid in cash; choosing Card is kept and the row says "Card".
    func testCashIsTheStartAndCardIsKept() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Lunch 120 kronor")
        app.buttons["home-type-go"].tap()

        let cash = app.buttons["payment-choice-cash"]
        reveal(app, cash)
        XCTAssertEqual(cash.value as? String, "Chosen", "a new expense does not start as cash")
        let card = app.buttons["payment-choice-card"]
        card.tap()
        XCTAssertEqual(card.value as? String, "Chosen")
        app.buttons["entry-save"].tap()

        let row = app.buttons["expense-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("Card"), "the row does not say Card: \(row.label)")
        row.tap()
        let saved = app.buttons["payment-choice-card"]
        reveal(app, saved)
        XCTAssertEqual(saved.value as? String, "Chosen", "Card was not kept")
    }

    /// 1.31 (his ask): who it was for is three buttons on one line of the check sheet (1.43: Martin, AMS, Anna). One tap chooses; no list opens; only one is chosen at a time.
    func testWhoItWasForIsOneTapOnOneLine() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Stamps 30 kronor")
        app.buttons["home-type-go"].tap()

        let buttons = (0..<3).map { app.buttons["consumer-choice-\($0)"] }
        reveal(app, buttons[2])
        let width: CGFloat = app.windows.firstMatch.frame.width
        let line: CGFloat = buttons[0].frame.midY
        let half: CGFloat = buttons[0].frame.height / 2
        for (i, b) in buttons.enumerated() {
            XCTAssertTrue(b.exists && b.isHittable, "person button \(i) is not on the sheet")
            XCTAssertEqual(b.frame.midY, line, accuracy: half, "person button \(i) is not on the same line")
            XCTAssertLessThanOrEqual(b.frame.maxX, width, "person button \(i) runs off the screen")
        }

        buttons[2].tap()
        // Still on the check sheet: the tap chose, it did not open a list.
        XCTAssertTrue(app.buttons["entry-save"].exists, "a tap on the third name left the check sheet")
        XCTAssertEqual(buttons[2].value as? String, "Chosen", "the third name is not chosen after one tap")
        XCTAssertNotEqual(buttons[0].value as? String, "Chosen", "the first name is still chosen too")
        buttons[1].tap()
        XCTAssertEqual(buttons[1].value as? String, "Chosen", "the second name is not chosen after one tap")
        XCTAssertNotEqual(buttons[2].value as? String, "Chosen", "the third name is still chosen too")
    }

    /// 1.9: the row says who it was for (his colours), and the third name is a choice.
    func testTheRowShowsWhoItWasFor() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Flowers 120 kronor")
        app.buttons["home-type-go"].tap()
        let third = app.buttons["consumer-choice-2"]
        reveal(app, third)
        third.tap()
        XCTAssertEqual(third.value as? String, "Chosen")
        app.buttons["entry-save"].tap()

        let row = app.buttons["expense-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("for Anna"), "the row reads '\(row.label)'")
    }

    /// 1.7 (his ask): a new place typed on the check sheet is kept, and the next expense at the
    /// same GPS fix starts there (the fix is set with -uiTestingFix: no location in UI tests).
    func testAPlaceIsKeptAndOfferedAtTheSameSpot() {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingFix", "59.3430,18.0490",
                                "-manualCurrency", "SEK", "-dictationLanguage", "en-US",
                                "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Milk 25 kronor")
        app.buttons["home-type-go"].tap()

        let value = app.staticTexts["entry-place-value"]
        // 1.36: the Cash/Card line pushes the place lower; scroll to it.
        reveal(app, value)
        XCTAssertEqual(value.label, "No place", "a first expense has no place yet")
        app.buttons["entry-place"].tap()
        let name = app.textFields["place-new-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10), "the place list has no line for a new place")
        name.tap()
        name.typeText("ICA Odenplan")
        app.buttons["place-new-add"].tap()
        XCTAssertTrue(value.waitForExistence(timeout: 10))
        XCTAssertEqual(value.label, "ICA Odenplan")
        app.buttons["entry-save"].tap()

        // The second expense, on the same spot: the place is already there.
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Bread 30 kronor")
        app.buttons["home-type-go"].tap()
        reveal(app, app.staticTexts["entry-place-value"])
        XCTAssertEqual(app.staticTexts["entry-place-value"].label, "ICA Odenplan",
                       "the place used at this GPS fix was not offered")
        // 1.8: and the sheet says it was filled in by itself, from the same spot.
        let auto = app.staticTexts["entry-place-auto"]
        XCTAssertTrue(auto.waitForExistence(timeout: 10), "no 'auto' note beside the place")
        XCTAssertEqual(auto.label, "auto · 0 m away")

        // And it is listed under Nearby, first.
        app.buttons["entry-place"].tap()
        let first = app.buttons["place-choice-0"]
        XCTAssertTrue(first.waitForExistence(timeout: 10), "the place list has no places")
        XCTAssertTrue(first.label.contains("ICA Odenplan"), "the first place reads '\(first.label)'")
        // 1.15: with its distance; 1.16: Nearest first keeps it on top and flips the button.
        XCTAssertTrue(first.label.contains("0 m"), "no distance on the place: '\(first.label)'")
        // 1.17: the small map is at the bottom.
        app.swipeUp()
        XCTAssertTrue(app.descendants(matching: .any)["place-map"].firstMatch.waitForExistence(timeout: 5), "no map on the Place page")
        app.swipeDown()
        let sort = app.buttons["place-sort"]
        XCTAssertTrue(sort.waitForExistence(timeout: 10), "no Nearest first button")
        sort.tap()
        XCTAssertEqual(sort.label, "Usual order")
        XCTAssertTrue(app.buttons["place-choice-0"].label.contains("ICA Odenplan"))
        sort.tap()
    }

    /// 1.7 (his ask): Settings › Places renames a place, and the expense moves with it.
    func testRenamingAPlaceMovesItsExpenses() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Milk 25 kronor")
        app.buttons["home-type-go"].tap()
        let place = app.buttons["entry-place"]
        reveal(app, place) // 1.36: below the Cash/Card line
        place.tap()
        let name = app.textFields["place-new-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Ica")
        app.buttons["place-new-add"].tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10))
        app.buttons["entry-save"].tap()

        XCTAssertTrue(app.buttons["home-settings"].waitForExistence(timeout: 10))
        tapBottom(app, "home-settings")
        app.buttons["settings-places"].tap()
        let row = app.buttons["places-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Settings › Places is empty")
        XCTAssertTrue(row.label.contains("Ica"), "the place reads '\(row.label)'")
        row.tap()
        let rename = app.textFields["places-rename-name"]
        XCTAssertTrue(rename.waitForExistence(timeout: 10), "no field to rename the place")
        rename.tap()
        // The cursor goes to the end of the short name: deletes clear it, extra ones do nothing.
        rename.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "Ica Odenplan")
        app.buttons["places-rename-save"].tap()
        let renamed = app.buttons["places-row-0"]
        XCTAssertTrue(renamed.waitForExistence(timeout: 10))
        expectation(for: NSPredicate(format: "label CONTAINS 'Ica Odenplan'"), evaluatedWith: renamed)
        waitForExpectations(timeout: 10)

        // The expense itself moved: its check sheet shows the new name.
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["settings-done"].tap()
        let expense = app.buttons["expense-row-0"]
        XCTAssertTrue(expense.waitForExistence(timeout: 10))
        expense.tap()
        let value = app.staticTexts["entry-place-value"]
        reveal(app, value) // 1.36: below the Cash/Card line
        XCTAssertEqual(value.label, "Ica Odenplan")
    }

    private func launch(fix: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingFix", fix,
                                "-manualCurrency", "SEK", "-dictationLanguage", "en-US",
                                "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    /// The check sheet's lower rows sit below a half-high sheet and are only made when scrolled
    /// to: swipe up until the element is there and can be tapped.
    private func reveal(_ app: XCUIApplication, _ element: XCUIElement) {
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10), "the check sheet did not open")
        for _ in 0..<4 where !(element.exists && element.isHittable) {
            app.swipeUp()
            _ = element.waitForExistence(timeout: 2)
        }
        XCTAssertTrue(element.exists, "\(element) is not on the check sheet")
    }

    /// 1.8 (concepts A and C): a saved expense keeps its GPS fix and its accuracy; the small map
    /// on the check sheet opens the big one with the position in numbers.
    func testTheCheckSheetShowsWhereItWasLogged() {
        let app = launch(fix: "59.3430,18.0490,8")
        add(app, "Milk 25 kronor")

        let row = app.buttons["expense-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        // Found by its identifier whatever kind of element the map row turns into.
        let map = app.descendants(matching: .any)["entry-map"].firstMatch
        reveal(app, map)
        // Since 1.60 the map can sit at the very bottom edge, where a tap does not count.
        for _ in 0..<3 where map.frame.maxY > app.windows.firstMatch.frame.maxY - 40 { scrollUpALittle(app) }
        map.tap()

        // 1.60: the sheet can still be half high here, with the numbers below the big map.
        let position = app.staticTexts["map-position"]
        _ = position.waitForExistence(timeout: 5)
        for _ in 0..<4 where !position.exists {
            scrollUpALittle(app)
            _ = position.waitForExistence(timeout: 2)
        }
        XCTAssertTrue(position.waitForExistence(timeout: 10), "the big map shows no position")
        XCTAssertEqual(position.label, "59.343000, 18.049000")
        let accuracy = app.staticTexts["map-accuracy"]
        XCTAssertTrue(accuracy.waitForExistence(timeout: 10), "the accuracy was not kept with the expense")
        XCTAssertEqual(accuracy.label, "±8 m")
        XCTAssertTrue(app.buttons["map-open"].exists, "no Open in Maps")
    }

    /// 1.8 (concept B): Today on the map counts the expenses with a position and lists them.
    func testTodayIsShownOnTheMap() {
        let app = launch(fix: "59.3430,18.0490,8")
        add(app, "Coffee 45 kronor")

        tapBottom(app, "home-map")
        let count = app.staticTexts["todaymap-count"]
        XCTAssertTrue(count.waitForExistence(timeout: 10), "Today on the map did not open")
        XCTAssertEqual(count.label, "1 of 1 have a position")
        let first = app.buttons["todaymap-row-0"]
        XCTAssertTrue(first.waitForExistence(timeout: 10), "the expense is not listed under the map")
        XCTAssertTrue(first.label.contains("Coffee"), "the row reads '\(first.label)'")
        // 1.25 (his ask): the map switches to This week, Last week and Month.
        let span = app.segmentedControls["map-span"]
        XCTAssertTrue(span.exists, "no Today / This week / Last week / Month switch on the map")
        // 1.26 (his ask): This week colours the pins by day and says which colour is which day.
        span.buttons["This week"].tap()
        let today = Date().formatted(.dateTime.weekday(.abbreviated))
        let dayButton = app.buttons["todaymap-day-\(today)"]
        XCTAssertTrue(dayButton.waitForExistence(timeout: 10), "no \(today) button under the week map")
        // 1.27 (his yes): tap a day = only that day; tap again = the whole week.
        let hint = app.staticTexts["todaymap-day-hint"]
        XCTAssertTrue(hint.exists, "the screen does not say what the day buttons do")
        dayButton.tap()
        XCTAssertTrue(hint.label.hasPrefix("Only"), "after the tap the hint reads '\(hint.label)'")
        XCTAssertTrue(app.buttons["todaymap-row-0"].exists, "today's coffee is gone when only today shows")
        dayButton.tap()
        XCTAssertTrue(hint.label.hasPrefix("Tap"), "the whole week did not come back: '\(hint.label)'")
        span.buttons["Last week"].tap()
        XCTAssertTrue(app.staticTexts["todaymap-empty"].waitForExistence(timeout: 10), "today's coffee shows under Last week")
        span.buttons["Month"].tap()
        XCTAssertTrue(app.buttons["todaymap-row-0"].waitForExistence(timeout: 10), "today's coffee is missing from Month")
    }

    /// 1.30 (his yes): with two pins on the map, a line under it says how long the route is.
    func testTheRouteSaysHowLong() {
        let app = launch(fix: "59.3430,18.0490,8")
        add(app, "Coffee 45 kronor")
        add(app, "Bread 30 kronor")

        tapBottom(app, "home-map")
        let length = app.staticTexts["todaymap-route-length"]
        XCTAssertTrue(length.waitForExistence(timeout: 10), "no route length under the map")
        XCTAssertTrue(length.label.hasPrefix("Route: "), "the length line reads '\(length.label)'")
    }

    /// 1.20 (his ask): This week folds open with all of this week's expenses, in whole euros.
    func testThisWeekFoldsOpenInWholeEuros() {
        let app = launch()
        add(app, "Coffee 7 euros 50")

        // 1.25 (his pick): a small card instead of the line.
        let toggle = app.buttons["day-tile-this-week"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "there is no This week card")
        XCTAssertFalse(app.buttons["this-week-row-0"].exists, "this week is not folded at the start")
        toggle.tap()
        let row = app.buttons["this-week-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "a tap did not open this week")
        XCTAssertTrue(row.label.contains("Coffee"), "the row reads '\(row.label)'")
        // 1.25: the card carries the total; opened, a line says how many.
        XCTAssertTrue(toggle.label.hasPrefix("This week, ") && toggle.label.contains("75"), "the card reads '\(toggle.label)'")
        XCTAssertEqual(app.staticTexts["this-week-count"].label, "1 expense")
        XCTAssertFalse(app.descendants(matching: .any)["this-week-top-note"].exists, "a top-five line with one expense")
        XCTAssertTrue(row.label.contains("8") && !row.label.contains("7.5") && !row.label.contains("7,5"),
                      "not a whole euro: '\(row.label)'")
        // 1.21 (his yes): the row says which day, e.g. "Fri 11:49".
        let day = Date().formatted(.dateTime.weekday(.abbreviated))
        XCTAssertTrue(row.label.contains(day), "no weekday '\(day)' in '\(row.label)'")
        toggle.tap()
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: row)
        waitForExpectations(timeout: 10)
    }

    /// 1.23 (his ask): an opened week tints its five highest expenses; the sixth stays plain.
    func testTheWeeksFiveHighestAreTinted() {
        let app = launch()
        for line in ["Tea 5 kronor", "Lunch 120 kronor", "Taxi 90 kronor", "Book 80 kronor", "Cake 60 kronor", "Bus 40 kronor"] {
            add(app, line)
        }
        // 1.25 (his pick): a small card instead of the line.
        let toggle = app.buttons["day-tile-this-week"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "there is no This week card")
        toggle.tap()
        let top = app.buttons["this-week-row-0"]       // Bus, newest
        XCTAssertTrue(top.waitForExistence(timeout: 10), "a tap did not open this week")
        XCTAssertEqual(top.value as? String, "Top five", "Bus 40 kr is one of the five highest")
        // 1.24 (his yes): the card says what the tint means.
        XCTAssertTrue(app.descendants(matching: .any)["this-week-top-note"].exists, "no '= the 5 highest' line")
        let tea = app.buttons["this-week-row-5"]       // Tea, oldest and smallest
        app.swipeUp()
        XCTAssertTrue(tea.waitForExistence(timeout: 10), "no sixth row")
        XCTAssertNotEqual(tea.value as? String, "Top five", "Tea 5 kr is not one of the five highest")
    }

    /// 1.12 (his ask): yesterday's expenses sit folded under Today; a tap opens them, another folds them.
    func testYesterdayFoldsOpenUnderToday() {
        let app = launch()
        add(app, "Taxi 300 kronor yesterday")

        // 1.25 (his pick): a small card with yesterday's total and count.
        let toggle = app.buttons["day-tile-yesterday"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "there is no Yesterday card")
        XCTAssertTrue(toggle.label.contains("300"), "the Yesterday card reads '\(toggle.label)'")
        XCTAssertEqual(toggle.value as? String, "1 expense")
        XCTAssertFalse(app.buttons["yesterday-row-0"].exists, "yesterday is not folded at the start")
        // 1.18: the quiet This week line (yesterday's taxi counts unless today is the first day
        // of the week: Sunday in the tests' en_US, Monday on his phone).
        let firstDay = Calendar.current.component(.weekday, from: Date()) == Calendar.current.firstWeekday
        if !firstDay {
            XCTAssertEqual(app.buttons["day-tile-this-week"].value as? String, "1 expense", "no This week card")
        }
        XCTAssertTrue(app.staticTexts["today-empty"].exists, "yesterday's taxi was counted as today")

        toggle.tap()
        let row = app.buttons["yesterday-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "a tap did not open yesterday")
        XCTAssertTrue(row.label.contains("Taxi"), "the row reads '\(row.label)'")
        // 1.25: one card open at a time — Last week (empty) does nothing, a second tap closes.
        // On the first day of the week yesterday's taxi is in Last week (red on Sunday 22 Nov 2026).
        let lastWeek = app.buttons["day-tile-last-week"]
        if firstDay {
            XCTAssertEqual(lastWeek.value as? String, "1 expense", "yesterday's taxi is not in Last week")
        } else {
            XCTAssertFalse(lastWeek.isEnabled, "an empty Last week card can be tapped")
        }
        toggle.tap()
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: row)
        waitForExpectations(timeout: 10)
    }

    /// 1.56 (his ask): several photos, receipts kept apart from keepsakes; kept with the expense,
    /// shown small on its row, big when tapped, and moved to the other row by press and hold.
    /// (UI tests cannot use the camera or the photo library: there "Choose" puts in a made-up picture.)
    func testReceiptsAndKeepsakesAreKeptApart() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Lunch 120 kronor")
        app.buttons["home-type-go"].tap()

        let receipts = app.buttons["entry-receipts-choose"]
        reveal(app, receipts)
        receipts.tap()
        receipts.tap()
        let keepsakes = app.buttons["entry-keepsakes-choose"]
        reveal(app, keepsakes)
        keepsakes.tap()
        XCTAssertTrue(app.staticTexts["entry-receipts-count"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["entry-receipts-count"].label, "2")
        XCTAssertEqual(app.staticTexts["entry-keepsakes-count"].label, "1")
        app.buttons["entry-save"].tap()

        let row = app.buttons["expense-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("Photo"), "the row shows no photo: '\(row.label)'")

        row.tap()
        let count = app.staticTexts["entry-receipts-count"]
        reveal(app, count)
        XCTAssertEqual(count.label, "2", "the receipts were not kept")
        XCTAssertEqual(app.staticTexts["entry-keepsakes-count"].label, "1", "the keepsake was not kept")

        let first = app.buttons["entry-receipts-photo-0"]
        first.tap()
        XCTAssertTrue(app.images["photo-viewer-image"].waitForExistence(timeout: 10), "the big photo did not open")
        app.buttons["photo-viewer-done"].tap()
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        first.press(forDuration: 1.2)
        let move = app.buttons["Move to Keepsakes"]
        XCTAssertTrue(move.waitForExistence(timeout: 10), "press and hold shows no Move")
        move.tap()
        XCTAssertTrue(app.staticTexts["entry-keepsakes-count"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["entry-receipts-count"].label, "1")
        XCTAssertEqual(app.staticTexts["entry-keepsakes-count"].label, "2")

        XCTAssertTrue(app.buttons["entry-keepsakes-photo-1"].exists, "the moved photo is not under Keepsakes")
    }

    /// 1.5: the Shortcuts action's request reaches the main screen and starts dictation once
    /// (in UI tests the microphone is not used: the request is counted on `home-dictate`).
    func testTheShortcutsActionStartsDictation() {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingDictateRequest", "-manualCurrency", "SEK",
                                "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let mic = app.buttons["home-dictate"]
        XCTAssertTrue(mic.waitForExistence(timeout: 10))
        expectation(for: NSPredicate(format: "value == 'requests 1'"), evaluatedWith: mic)
        waitForExpectations(timeout: 10)
    }

    /// 1.4 (his ask): a new expense whose description has no category yet starts in Café.
    func testANewExpenseStartsInTheDefaultCategory() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Taxi 300 kronor")
        app.buttons["home-type-go"].tap()
        let value = app.staticTexts["entry-category-value"]
        XCTAssertTrue(value.waitForExistence(timeout: 10), "the check sheet shows no category")
        XCTAssertEqual(value.label, "Café")

        // 1.4: the date and time are quiet labels; a tap opens the calendar, Cancel closes it.
        app.buttons["entry-time"].tap()
        XCTAssertTrue(app.datePickers["entry-time-picker"].waitForExistence(timeout: 10), "no calendar opened")
        app.buttons["entry-time-cancel"].tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10))
    }

    /// 1.2: Statistics counts this week in kronor, euros at the day's rate (10 in UI tests).
    func testStatisticsCountTheWeekInKronor() {
        let app = launch()
        add(app, "Taxi 12 euros 50")
        add(app, "Coffee 45 kronor")

        tapBottom(app, "home-statistics")
        let week = app.staticTexts["stats-week-total"]
        XCTAssertTrue(week.waitForExistence(timeout: 10), "Statistics shows no week total")
        expectation(for: NSPredicate(format: "label CONTAINS '170'"), evaluatedWith: week)
        waitForExpectations(timeout: 10)
    }

    /// 1.44: Statistics shows the grey ones; one tap moves a whole group to a person, after a question.
    func testNotAssignedMovesTheGreyOnes() {
        let app = launch(extra: ["-greySample"])
        tapBottom(app, "home-statistics")
        let row = app.buttons["stats-unassigned"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "no Not assigned row")
        row.tap()
        let anna = app.buttons["unassigned-0-2"]
        XCTAssertTrue(anna.waitForExistence(timeout: 10))
        anna.tap()
        XCTAssertTrue(app.staticTexts["unassigned-question"].waitForExistence(timeout: 10), "no question in the page")
        app.buttons.matching(identifier: "unassigned-confirm").firstMatch.tap()
        XCTAssertTrue(app.staticTexts["unassigned-empty"].waitForExistence(timeout: 10), "the grey ones are still there")
    }

    /// 1.46: each grey expense is listed with its own buttons; one tap and "Set to" move only that one.
    func testNotAssignedMovesOneExpense() {
        let app = launch(extra: ["-greySample"])
        tapBottom(app, "home-statistics")
        let row = app.buttons["stats-unassigned"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "no Not assigned row")
        row.tap()
        let second = app.buttons["unassigned-e0-1-0"]
        XCTAssertTrue(second.waitForExistence(timeout: 10), "the two grey expenses are not listed")
        app.buttons["unassigned-e0-0-2"].tap()
        let question = app.staticTexts["unassigned-question"]
        XCTAssertTrue(question.waitForExistence(timeout: 10), "no question in the page")
        XCTAssertTrue(question.label.contains("Set 1 expense "), "the question is '\(question.label)'")
        app.buttons["unassigned-cancel"].tap()
        XCTAssertFalse(question.waitForExistence(timeout: 2), "Cancel left the question")
        XCTAssertTrue(second.exists, "Cancel changed something")
        app.buttons["unassigned-e0-0-2"].tap()
        app.buttons.matching(identifier: "unassigned-confirm").firstMatch.tap()
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: second)
        waitForExpectations(timeout: 10)
        XCTAssertTrue(app.buttons["unassigned-e0-0-0"].exists, "the other grey expense is gone too")
    }

    /// 1.19: search finds an expense, the monthly report offers its PDF, and a delete can be undone.
    func testSearchReportAndUndo() {
        let app = launch()
        add(app, "Coffee 45 kronor")
        add(app, "Taxi 300 kronor")

        tapBottom(app, "home-statistics")
        XCTAssertTrue(app.buttons["stats-search"].waitForExistence(timeout: 10), "no Search expenses in Statistics")
        app.buttons["stats-search"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10), "the Search page has no search field")
        search.tap()
        search.typeText("taxi")
        let found = app.buttons["search-row-0"]
        XCTAssertTrue(found.waitForExistence(timeout: 10), "the search found nothing")
        XCTAssertTrue(found.label.contains("Taxi"), "the search found '\(found.label)'")
        XCTAssertFalse(app.buttons["search-row-1"].exists, "the search found too much")
        // The search bar's own close button: "Close" on iOS 26+, "Cancel" before.
        for name in ["Close", "Cancel"] where app.buttons[name].exists { app.buttons[name].tap(); break }
        XCTAssertTrue(app.buttons["BackButton"].firstMatch.waitForExistence(timeout: 10), "no way back from Search")
        app.buttons["BackButton"].firstMatch.tap()

        XCTAssertTrue(app.buttons["stats-report"].waitForExistence(timeout: 10), "no Monthly report in Statistics")
        app.buttons["stats-report"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["report-share"].firstMatch.waitForExistence(timeout: 10),
                      "the report has no Share PDF button")
        // 1.40: the month as one coloured bar, and a coloured row for each category.
        XCTAssertTrue(app.descendants(matching: .any)["report-stacked-bar"].firstMatch.exists, "the report has no coloured bar")
        XCTAssertTrue(app.descendants(matching: .any)["report-category-0"].firstMatch.exists, "the report has no category row")
        // 1.41: the same month as an Excel sheet.
        XCTAssertTrue(app.descendants(matching: .any)["report-share-excel"].firstMatch.waitForExistence(timeout: 10),
                      "the report has no Share Excel sheet button")
        app.buttons["BackButton"].firstMatch.tap()
        XCTAssertTrue(app.buttons["stats-search"].waitForExistence(timeout: 10))
        app.buttons["BackButton"].firstMatch.tap()   // Statistics is pushed from the main screen

        // Undo: swipe the first row away, then bring it back.
        let row = app.buttons["expense-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.swipeLeft()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["today-count"].label.contains("1 expense"), "the delete did not delete")
        let undo = app.buttons["undo-button"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10), "no Undo after a delete")
        undo.tap()
        // The simulator can swallow the first touch after a swipe-delete; a second tap then takes.
        sleep(1)
        if undo.exists { undo.tap() }
        expectation(for: NSPredicate(format: "label == '2 expenses'"), evaluatedWith: app.staticTexts["today-count"])
        waitForExpectations(timeout: 10)
    }

    /// 1.59: Notes on the check sheet: Return is a new line, Save keeps it, it is there when the expense opens again.
    func testNotesAreKept() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Cinnamonbun 45 kronor")
        app.buttons["home-type-go"].tap()
        let notes = app.descendants(matching: .any)["entry-notes"]
        reveal(app, notes)
        notes.tap()
        notes.typeText("Best in town\nby the sea")
        app.buttons["entry-save"].tap()
        let row = app.staticTexts["Cinnamonbun"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the expense is not in the list")
        row.tap()
        let again = app.descendants(matching: .any)["entry-notes"]
        reveal(app, again)
        XCTAssertEqual(again.value as? String, "Best in town\nby the sea")
    }

    /// 1.41: a tag typed on the check sheet is found by the search; a photo can be read as a receipt
    /// (the test picture has no text: the note says so); "Your year" opens with its total.
    func testTagsReceiptAndYear() {
        let app = launch()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Coffee 45 kronor")
        app.buttons["home-type-go"].tap()
        let tags = app.textFields["entry-tags"]
        reveal(app, tags)
        tags.tap()
        tags.typeText("Birthday")
        let choose = app.buttons["entry-receipts-choose"]
        reveal(app, choose)
        choose.tap()
        let read = app.buttons["entry-receipt-read"]
        reveal(app, read)
        read.tap()
        XCTAssertTrue(app.staticTexts["entry-receipt-note"].waitForExistence(timeout: 30), "reading the receipt said nothing")
        app.buttons["entry-save"].tap()
        XCTAssertTrue(app.textFields["home-type-field"].waitForExistence(timeout: 10))

        tapBottom(app, "home-statistics")
        XCTAssertTrue(app.buttons["stats-search"].waitForExistence(timeout: 10))
        app.buttons["stats-search"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("birthday")
        XCTAssertTrue(app.buttons["search-row-0"].waitForExistence(timeout: 10), "the tag was not found by the search")
        for name in ["Close", "Cancel"] where app.buttons[name].exists { app.buttons[name].tap(); break }
        app.buttons["BackButton"].firstMatch.tap()

        XCTAssertTrue(app.buttons["stats-year"].waitForExistence(timeout: 10), "no Your year in Statistics")
        app.buttons["stats-year"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["year-total"].firstMatch.waitForExistence(timeout: 10), "Your year shows no total")
    }

    /// 1.45: the items of a receipt are listed on the check sheet, with a button to translate them to English
    /// (the test adds two items by launch argument; a real scan needs a real receipt).
    func testReceiptItemsAreListedWithTranslate() {
        let app = launch(extra: ["-itemsSample"])
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Shop 52 kronor")
        app.buttons["home-type-go"].tap()
        let first = app.staticTexts["entry-item-0"]
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10))
        reveal(app, first)
        XCTAssertTrue(first.exists, "no items on the sheet")
        XCTAssertTrue(app.staticTexts["entry-item-1"].exists)
        XCTAssertTrue(app.buttons["entry-items-translate"].exists, "no Translate to English")
    }

    /// 1.42: "Scan receipt" on the main screen opens the check sheet with the photo and what was read
    /// (the test picture has no text: the note says so); Cancel leaves nothing behind.
    func testScanReceiptOpensTheCheckSheet() {
        let app = launch()
        let scan = app.buttons["home-scan-receipt"]
        XCTAssertTrue(scan.waitForExistence(timeout: 10), "no Scan receipt on the main screen")
        scan.tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 30), "the check sheet did not open")
        let note = app.staticTexts["entry-receipt-note"]
        reveal(app, note)
        XCTAssertTrue(note.label.contains("Could not read"), "the note reads '\(note.label)'")
        XCTAssertTrue(app.descendants(matching: .any)["entry-receipts-photo-0"].firstMatch.exists, "the receipt photo is not on the sheet")
        app.buttons["entry-cancel"].tap()
        XCTAssertTrue(app.buttons["home-scan-receipt"].waitForExistence(timeout: 10))
    }

    /// 1.38: Settings › Backup — a new install has no backup ("Never") and offers both buttons;
    /// and the "This month" card is not there when last month has nothing to compare with.
    func testTheBackupScreenStartsWithNever() {
        let app = launch()
        XCTAssertFalse(app.otherElements["month-card"].exists, "the month card shows with nothing to compare")
        tapBottom(app, "home-settings")
        let row = app.buttons["settings-backup"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(app.staticTexts["backup-last"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["backup-last"].label, "Never")
        XCTAssertTrue(app.buttons["backup-now"].exists)
        XCTAssertTrue(app.buttons["backup-restore"].exists)
    }

    /// 1.43: the three names are fixed — Martin, AMS, Anna — and Settings has no list to change.
    func testTheWhoNamesAreFixed() {
        let app = launch()
        tapBottom(app, "home-settings")
        XCTAssertTrue(app.buttons["settings-places"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["settings-who"].exists, "the rename screen is gone")
        app.buttons["settings-done"].tap()
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Stamps 30 kronor")
        app.buttons["home-type-go"].tap()
        let button = app.buttons["consumer-choice-0"]
        reveal(app, button)
        XCTAssertEqual(button.label, "Martin")
        XCTAssertEqual(app.buttons["consumer-choice-1"].label, "AMS")
        XCTAssertEqual(app.buttons["consumer-choice-2"].label, "Anna")
        XCTAssertFalse(app.buttons["consumer-choice-3"].exists, "no fourth button")
    }

    /// 1.35 (his ask): a place gets a photo in Settings › Places; it shows beside the place's
    /// name in the chooser and on the check sheet. An expense entered later keeps no phone
    /// position; choosing a place with a position gives it the place's position.
    func testAPlaceHasAPhotoAndGivesItsPosition() {
        let app = launch(fix: "59.3430,18.0490,8")
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Milk 25 kronor")
        app.buttons["home-type-go"].tap()
        let place = app.buttons["entry-place"]
        reveal(app, place) // 1.36: below the Cash/Card line
        place.tap()
        let name = app.textFields["place-new-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Ica")
        app.buttons["place-new-add"].tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10))
        app.buttons["entry-save"].tap()

        // The photo, on the place's page.
        XCTAssertTrue(app.buttons["home-settings"].waitForExistence(timeout: 10))
        tapBottom(app, "home-settings")
        app.buttons["settings-places"].tap()
        let row = app.buttons["places-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Settings › Places is empty")
        row.tap()
        let choose = app.buttons["place-photo-choose"]
        XCTAssertTrue(choose.waitForExistence(timeout: 10), "the place page has no photo buttons")
        choose.tap()
        XCTAssertTrue(app.buttons["place-photo"].waitForExistence(timeout: 10), "the place page shows no photo")
        app.buttons["places-rename-save"].tap()
        XCTAssertTrue(app.buttons["places-row-0"].waitForExistence(timeout: 10))
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["settings-done"].tap()

        // Entered later: no place by itself and no phone position.
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Coffee 30 kronor yesterday")
        app.buttons["home-type-go"].tap()
        let later = app.staticTexts["entry-map-later"]
        reveal(app, later)
        XCTAssertEqual(app.staticTexts["entry-place-value"].label, "No place")
        app.buttons["entry-place"].tap()
        XCTAssertTrue(app.images["place-thumb-0"].waitForExistence(timeout: 10), "the chooser shows no place photo")
        app.buttons["place-choice-0"].tap()
        XCTAssertTrue(app.images["entry-place-photo"].waitForExistence(timeout: 10), "the check sheet shows no place photo")
        let caption = app.staticTexts["entry-map-caption"]
        reveal(app, caption)
        XCTAssertEqual(caption.label, "Position of Ica")
        XCTAssertFalse(app.staticTexts["entry-map-later"].exists)
    }

    /// 1.35 (his ask): the Home Screen action "On the map" opens Today on the map.
    func testTheHomeScreenMapActionOpensTheMap() {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingQuickAction", "map", "-manualCurrency", "SEK",
                                "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.staticTexts["todaymap-count"].waitForExistence(timeout: 10), "the map did not open")
    }
    /// 1.48: Steward's list (stood in for by a launch argument) replaces the categories; the
    /// expenses of the old "Café" move to "Fika" and nothing is lost.
    func testStewardCategoriesReplaceTheList() {
        let app = launch(extra: ["-stewardCategoriesSample", "Fika|Gifts|Home"])
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Coffee 45")
        app.buttons["home-type-go"].tap()
        XCTAssertTrue(app.buttons["entry-save"].waitForExistence(timeout: 10))
        app.buttons["entry-save"].tap()
        XCTAssertTrue(app.buttons["expense-row-0"].waitForExistence(timeout: 10))

        tapBottom(app, "home-settings")
        app.buttons["settings-categories"].tap()
        let use = app.buttons["steward-use"]
        XCTAssertTrue(use.waitForExistence(timeout: 10), "no card with the Steward button")
        use.tap()
        XCTAssertTrue(app.buttons["steward-old-0"].waitForExistence(timeout: 10), "the old Café is not listed")
        XCTAssertTrue(app.buttons["steward-old-0"].label.contains("Fika"), "Café has no suggested home Fika")
        app.buttons["steward-apply"].tap()

        let row = app.buttons["categories-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the list did not come back")
        XCTAssertTrue(row.label.contains("Fika"), "the first category is not Fika")
        XCTAssertTrue(row.label.contains("1"), "the coffee did not move to Fika")
        XCTAssertFalse(app.buttons["steward-use"].exists, "the card is still there")
    }

    /// 1.49: a category with lines (stood in for by a launch argument) shows a second pick; a category without does not.
    func testStewardLinePick() {
        let app = launch(extra: ["-stewardLinesSample", "Café=Cafés,Bakery"])
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Coffee 45")
        app.buttons["home-type-go"].tap()
        let line = app.buttons["entry-line"]
        XCTAssertTrue(line.waitForExistence(timeout: 10), "no line pick under Café")
        line.tap()
        let second = app.buttons["line-choice-1"]
        XCTAssertTrue(second.waitForExistence(timeout: 10), "the lines did not open")
        let chosen = second.label
        second.tap()
        XCTAssertEqual(app.staticTexts["entry-line-value"].label, chosen, "the line is not shown")
        // Another category has no lines: the pick goes.
        app.buttons["entry-category"].tap()
        let other = app.buttons["category-choice-2"]
        XCTAssertTrue(other.waitForExistence(timeout: 10))
        other.tap()
        XCTAssertTrue(app.buttons["entry-category"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["entry-line"].exists, "the line pick is still there")
    }

    /// 1.61 (his ask): a category with just one line gives that line by itself.
    func testTheOnlyLineComesByItself() {
        let app = launch(extra: ["-stewardLinesSample", "Café=Only line"])
        let field = app.textFields["home-type-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Coffee 45")
        app.buttons["home-type-go"].tap()
        let line = app.staticTexts["entry-line-value"]
        XCTAssertTrue(line.waitForExistence(timeout: 10), "no line under Café")
        XCTAssertEqual(line.label, "Only line", "a new expense has no line")
        app.buttons["entry-category"].tap()
        XCTAssertTrue(app.buttons["category-choice-2"].waitForExistence(timeout: 10))
        app.buttons["category-choice-2"].tap()
        XCTAssertTrue(app.buttons["entry-category"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["entry-line"].exists, "another category still has the line")
        app.buttons["entry-category"].tap()
        XCTAssertTrue(app.buttons["category-choice-0"].waitForExistence(timeout: 10))
        app.buttons["category-choice-0"].tap()
        XCTAssertTrue(line.waitForExistence(timeout: 10))
        XCTAssertEqual(line.label, "Only line", "choosing the category did not give its only line")
    }

    /// 1.50: Settings › Categories shows each category's Steward lines under its name.
    func testStewardLinesInCategories() {
        let app = launch(extra: ["-stewardLinesSample", "Café=Cafés,Bakery"])
        XCTAssertTrue(app.buttons["home-settings"].waitForExistence(timeout: 10))
        tapBottom(app, "home-settings")
        app.buttons["settings-categories"].tap()
        let row = app.buttons["categories-row-0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "no categories")
        XCTAssertTrue(row.label.contains("Café"), "the first category is not Café")
        XCTAssertTrue(row.label.contains("Cafés · Bakery"), "the lines of Café are not shown: '\(row.label)'")
        XCTAssertFalse(app.buttons["categories-row-1"].label.contains("Cafés"), "a category without lines shows lines")
        XCTAssertFalse(app.staticTexts["categories-no-lines"].exists, "the no-lines note shows although there are lines")
    }

    /// 1.50: Steward's file without lines (an older Steward) says so in Settings › Categories.
    func testStewardFileWithoutLinesSaysSo() {
        let app = launch(extra: ["-stewardCategoriesSample", "Fika|Gifts"])
        XCTAssertTrue(app.buttons["home-settings"].waitForExistence(timeout: 10))
        tapBottom(app, "home-settings")
        app.buttons["settings-categories"].tap()
        XCTAssertTrue(app.staticTexts["categories-no-lines"].waitForExistence(timeout: 10), "no note that Steward's file has no lines")
    }
}
