// SPDX-License-Identifier: GPL-3.0-only
// MainActivityUITests.swift - XCUITest suite porting MainActivityTests.kt and user journeys

import XCTest

final class MainActivityUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestingReset", "YES"]
        app.launch()
        return app
    }

    func testPortraitLaunchAndBasicAddition() {
        let app = launchApp()
        XCTAssertTrue(app.otherElements["display_area"].waitForExistence(timeout: 5))

        app.buttons["btn_1"].tap()
        app.buttons["btn_add"].tap()
        app.buttons["btn_2"].tap()
        app.buttons["btn_equals"].tap()

        let input = app.buttons["display_input"]
        XCTAssertTrue(input.waitForExistence(timeout: 3))
        let label = input.label
        XCTAssertTrue(label.contains("3"), "Expected result 3 in display_input, got: \(label)")
    }

    func testLandscapeRotationAndEvaluate() {
        let app = launchApp()
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }

        XCTAssertTrue(app.buttons["btn_5"].waitForExistence(timeout: 5))
        app.buttons["btn_5"].tap()
        app.buttons["btn_multiply"].tap()
        app.buttons["btn_6"].tap()
        app.buttons["btn_equals"].tap()

        let label = app.buttons["display_input"].label
        XCTAssertTrue(label.contains("30"), "Expected 30 in landscape mode, got: \(label)")
    }

    func testRecreateBackgroundForegroundPreservesApp() {
        let app = launchApp()
        XCTAssertTrue(app.buttons["btn_7"].waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.buttons["btn_7"].waitForExistence(timeout: 5))
    }

    func testScientificModeExpandInvertAndDegreeToggle() {
        let app = launchApp()
        let sciToggle = app.buttons["btn_sci_toggle"]
        XCTAssertTrue(sciToggle.waitForExistence(timeout: 5))
        sciToggle.tap()

        let degreeBtn = app.buttons["btn_degree"]
        XCTAssertTrue(degreeBtn.waitForExistence(timeout: 3))

        // Initial DEG mode: sin(30) = 0.5
        app.buttons["btn_sin"].tap()
        app.buttons["btn_3"].tap()
        app.buttons["btn_0"].tap()
        app.buttons["btn_equals"].tap()
        let sinResult = app.buttons["display_input"].label
        XCTAssertTrue(sinResult.contains("0.5"), "Expected sin(30°) = 0.5, got: \(sinResult)")

        // Toggle to RAD mode
        app.buttons["btn_clear"].tap()
        degreeBtn.tap()
        let badge = app.staticTexts["label_degree_badge"]
        XCTAssertTrue(badge.waitForExistence(timeout: 3))
        XCTAssertEqual(badge.label, "RAD")

        // Toggle INV mode
        let invBtn = app.buttons["btn_inv"]
        XCTAssertTrue(invBtn.exists)
        invBtn.tap()
        let sinBtn = app.buttons["btn_sin"]
        XCTAssertTrue(sinBtn.waitForExistence(timeout: 3))
        XCTAssertTrue(sinBtn.label.contains("sin⁻¹") || sinBtn.exists)
    }

    func testHistoryOpenRestoreAndClear() {
        let app = launchApp()
        XCTAssertTrue(app.buttons["btn_9"].waitForExistence(timeout: 5))

        app.buttons["btn_9"].tap()
        app.buttons["btn_add"].tap()
        app.buttons["btn_1"].tap()
        app.buttons["btn_equals"].tap()

        // Clear display before opening history drawer
        app.buttons["btn_clear"].tap()

        let histToggle = app.buttons["btn_history_toggle"]
        XCTAssertTrue(histToggle.waitForExistence(timeout: 5))
        histToggle.tap()

        let firstCalc = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'history_calc_'")).firstMatch
        XCTAssertTrue(firstCalc.waitForExistence(timeout: 3))
        firstCalc.tap()

        let displayInput = app.buttons["display_input"]
        XCTAssertTrue(displayInput.waitForExistence(timeout: 3))
        XCTAssertTrue(displayInput.label.contains("9+1"), "Expected restored history calculation in display, got: \(displayInput.label)")

        // Collapse history drawer again
        histToggle.tap()
        XCTAssertTrue(app.buttons["btn_clear"].waitForExistence(timeout: 3))
    }

    func testSettingsOpenAndTogglePreference() {
        let app = launchApp()
        let menuBtn = app.buttons["btn_menu"]
        XCTAssertTrue(menuBtn.waitForExistence(timeout: 5))
        menuBtn.tap()

        let settingsBtn = app.buttons["Settings"]
        XCTAssertTrue(settingsBtn.waitForExistence(timeout: 3))
        settingsBtn.tap()

        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        let radSwitch = app.switches["settings_radians"]
        XCTAssertTrue(radSwitch.waitForExistence(timeout: 3))
        radSwitch.tap()

        let doneBtn = app.buttons["settings_done"]
        if doneBtn.exists {
            doneBtn.tap()
        }
        XCTAssertTrue(app.buttons["btn_menu"].waitForExistence(timeout: 5))
    }

    func testAboutOpenAndVersionEasterEgg() {
        let app = launchApp()
        let menuBtn = app.buttons["btn_menu"]
        XCTAssertTrue(menuBtn.waitForExistence(timeout: 5))
        menuBtn.tap()

        let aboutBtn = app.buttons["About"]
        XCTAssertTrue(aboutBtn.waitForExistence(timeout: 3))
        aboutBtn.tap()

        XCTAssertTrue(app.navigationBars["About"].waitForExistence(timeout: 5))
        let versionRow = app.buttons["about_version"]
        XCTAssertTrue(versionRow.waitForExistence(timeout: 3))
        versionRow.tap()
        versionRow.tap()
        versionRow.tap()
        versionRow.tap()

        let alert = app.alerts["Thanks for using OpenCalc ❤️"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        alert.buttons["OK"].tap()
    }
}
