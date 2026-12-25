import XCTest

final class TikkunUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() { continueAfterFailure = true }

    private func launch(_ env: [String: String] = [:], guide: Bool = false) {
        app.launchEnvironment = ["UITEST_RESET": "1", "UITEST_DATE": "2026-12-25", "UITEST_FAKE_REC": "1"]
            .merging(env) { $1 }
        app.launchArguments = ["-seenGuide", guide ? "NO" : "YES"]
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private var column: XCUIElement { app.descendants(matching: .any).matching(identifier: "column").firstMatch }

    private func waitColumn() -> String {
        XCTAssertTrue(column.waitForExistence(timeout: 20), "no column")
        return column.label
    }

    func testGuide() {
        launch(guide: true)
        let next = app.buttons["next"]
        XCTAssertTrue(next.waitForExistence(timeout: 20))
        audit("0-guide1")
        next.tap(); shot("0-guide2")
        next.tap(); shot("0-guide3")
        next.tap()
        XCTAssertTrue(app.buttons["record"].waitForExistence(timeout: 10))
    }

    func testHomeAndModes() {
        launch()
        let bare = waitColumn()
        XCTAssertTrue(app.buttons["parasha"].label.contains("ויחי"), app.buttons["parasha"].label)
        XCTAssertTrue(bare.hasPrefix("ויחי"), bare)
        audit("1-home-tikkun")
        app.buttons["חומש"].firstMatch.tap()
        XCTAssertNotEqual(waitColumn(), bare)
        audit("2-home-chumash")
    }

    func testLargeLettersAndKetivQere() {
        launch(["UITEST_PARASHA": "bereshit"])
        XCTAssertTrue(waitColumn().hasPrefix("בראשית ברא אלהים"))
        shot("3-bereshit")
        app.terminate()
        launch(["UITEST_PARASHA": "vaetchanan", "UITEST_ALIYAH": "5", "UITEST_VERSE": "6:4"])
        _ = waitColumn()
        sleep(1); shot("4-shema")
        for (name, p, a, v) in [("5-noach", "noach", "3", "8:17"), ("6-vzot", "vzot-haberachah", "0", "33:2")] {
            app.terminate()
            launch(["UITEST_PARASHA": p, "UITEST_ALIYAH": a, "UITEST_VERSE": v])
            _ = waitColumn()
            sleep(1); shot("\(name)-tikkun")
            app.buttons["חומש"].firstMatch.tap()
            sleep(1); shot("\(name)-chumash")
            XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "qere-notes").firstMatch.waitForExistence(timeout: 10), name)
        }
    }

    func testPickerAndSpecialShabbat() {
        launch()
        _ = waitColumn()
        app.buttons["parasha"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        audit("7-picker")
        search.tap()
        search.typeText("משפטים")
        app.buttons["משפטים"].firstMatch.tap()
        XCTAssertTrue(waitColumn().hasPrefix("ואלה"))
        shot("8-mishpatim")
    }

    func testPagingRightToLeft() {
        launch()
        _ = waitColumn()
        let counter = app.staticTexts["counter"].firstMatch
        XCTAssertTrue(counter.label.hasPrefix("עמודה א "), counter.label)
        // בקריאה מימין לשמאל העמוד הבא נמצא משמאל, ולכן מחליקים ימינה
        app.scrollViews.firstMatch.swipeRight()
        sleep(1); shot("13-page2")
        XCTAssertTrue(counter.label.hasPrefix("עמודה ב "), counter.label)
    }

    func testPeekWithYad() {
        launch()
        _ = waitColumn()
        let yad = app.buttons["yad"].firstMatch
        XCTAssertTrue(yad.isHittable)
        yad.press(forDuration: 1.5)
        XCTAssertEqual(column.value as? String, "tikkun", "ההצצה נסגרת כשמרפים")
    }

    func testRecordingFlow() {
        launch()
        _ = waitColumn()
        let record = app.buttons["record"]
        XCTAssertFalse(app.buttons["play"].exists)
        record.tap(); shot("9-recording")
        record.tap()
        let play = app.buttons["play"]
        XCTAssertTrue(play.waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons["aliyah-0"].value as? String, "מוקלט")
        play.tap()
        XCTAssertEqual(column.value as? String, "chumash")
        shot("10-playing")
        app.buttons["מחיקת ההקלטה"].tap()
        let yes = app.buttons["כן, למחוק"].firstMatch
        XCTAssertTrue(yes.waitForExistence(timeout: 5))
        yes.tap()
        XCTAssertTrue(play.waitForNonExistence(timeout: 10))
    }

    func testCredits() {
        launch()
        app.buttons["גודל אותיות ומקורות"].tap()
        app.buttons["אותיות גדולות יותר"].tap()
        app.buttons["גודל אותיות ומקורות"].tap()
        app.buttons["קרדיטים ומקורות"].tap()
        XCTAssertTrue(app.buttons["סגור"].waitForExistence(timeout: 10))
        audit("11-credits")
        app.buttons["סגור"].tap()
        shot("12-bigger")
    }
}
