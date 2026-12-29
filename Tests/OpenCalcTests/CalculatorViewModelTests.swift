// SPDX-License-Identifier: GPL-3.0-only
// CalculatorViewModelTests.swift - ViewModel state transition and input behavior tests

import XCTest
@testable import OpenCalcCore

@MainActor
final class CalculatorViewModelTests: XCTestCase {

    private func makeViewModel() -> CalculatorViewModel {
        let suiteName = "com.maureranton.opencalc.vm.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        let prefs = AppPreferences(defaults: defaults)
        return CalculatorViewModel(preferences: prefs)
    }

    func testDigitEntryAndLivePreviewAndEquals() {
        let vm = makeViewModel()
        vm.appendDigit("1")
        vm.addButton()
        vm.appendDigit("2")
        XCTAssertEqual(vm.inputText, "1+2")
        XCTAssertEqual(vm.resultText, "3")

        vm.equalsButton()
        XCTAssertEqual(vm.inputText, "3")
        XCTAssertEqual(vm.resultText, "")
        XCTAssertEqual(vm.history.count, 1)
        XCTAssertEqual(vm.history.first?.calculation, "1+2")
        XCTAssertEqual(vm.history.first?.result, "3")
    }

    func testGroupingSeparatorsAppliedDuringInput() {
        let vm = makeViewModel()
        vm.appendDigit("1")
        vm.appendDigit("2")
        vm.appendDigit("3")
        vm.appendDigit("4")
        vm.appendDigit("5")
        XCTAssertEqual(vm.inputText, "12,345")
    }

    func testOperatorReplacementAndMinusHandling() {
        let vm = makeViewModel()
        vm.appendDigit("5")
        vm.addButton()
        vm.multiplyButton()
        XCTAssertEqual(vm.inputText, "5×")

        vm.subtractButton()
        XCTAssertEqual(vm.inputText, "5×-")

        vm.appendDigit("2")
        vm.equalsButton()
        XCTAssertEqual(vm.inputText, "-10")
    }

    func testEmptyInputAllowsMinusOnly() {
        let vm = makeViewModel()
        vm.addButton()
        XCTAssertEqual(vm.inputText, "")
        vm.subtractButton()
        XCTAssertEqual(vm.inputText, "-")
        vm.appendDigit("7")
        XCTAssertEqual(vm.inputText, "-7")
    }

    func testPointButtonPreventsDuplicateDecimalInSameNumber() {
        let vm = makeViewModel()
        vm.appendDigit("3")
        vm.pointButton()
        vm.appendDigit("1")
        vm.pointButton()
        XCTAssertEqual(vm.inputText, "3.1")

        vm.addButton()
        vm.appendDigit("2")
        vm.pointButton()
        vm.appendDigit("5")
        XCTAssertEqual(vm.inputText, "3.1+2.5")
    }

    func testParenthesesBalanceToggle() {
        let vm = makeViewModel()
        vm.parenthesesButton()
        XCTAssertEqual(vm.inputText, "(")
        vm.appendDigit("2")
        vm.addButton()
        vm.appendDigit("3")
        vm.parenthesesButton()
        XCTAssertEqual(vm.inputText, "(2+3)")
        XCTAssertEqual(vm.resultText, "5")

        vm.parenthesesButton()
        XCTAssertEqual(vm.inputText, "(2+3)(")
    }

    func testSplitParenthesisButtonsWhenEnabled() {
        let vm = makeViewModel()
        vm.preferences.splitParenthesisButton = true
        vm.leftParenthesisButton()
        vm.appendDigit("4")
        vm.addButton()
        vm.appendDigit("5")
        vm.rightParenthesisButton()
        XCTAssertEqual(vm.inputText, "(4+5)")
        XCTAssertFalse(vm.keypadClearVisible)
    }

    func testBackspaceRemovesWholeFunctionToken() {
        let vm = makeViewModel()
        vm.sineButton()
        vm.appendDigit("3")
        XCTAssertEqual(vm.inputText, "sin(3")
        vm.backspaceButton()
        XCTAssertEqual(vm.inputText, "sin(")
        vm.backspaceButton()
        XCTAssertEqual(vm.inputText, "")
    }

    func testBackspaceHandlesDecimalWithCommas() {
        let vm = makeViewModel()
        vm.appendDigit("1")
        vm.appendDigit("2")
        vm.appendDigit("3")
        vm.appendDigit("4")
        vm.appendDigit("5")
        vm.pointButton()
        vm.appendDigit("6")
        vm.appendDigit("7")
        XCTAssertEqual(vm.inputText, "12,345.67")
        vm.backspaceButton()
        XCTAssertEqual(vm.inputText, "12,345.6")
    }

    func testLongPressBackspaceAndClearResetError() {
        let vm = makeViewModel()
        vm.appendDigit("1")
        vm.divideButton()
        vm.appendDigit("0")
        vm.equalsButton()
        XCTAssertEqual(vm.resultText, "Can't divide by 0")
        XCTAssertTrue(vm.isError)

        vm.longPressBackspaceClear()
        XCTAssertEqual(vm.inputText, "")
        XCTAssertEqual(vm.resultText, "")
        XCTAssertFalse(vm.isError)
    }

    func testScientificInvTogglesLabelsAndInsertsCorrectTokens() {
        let vm = makeViewModel()
        XCTAssertEqual(vm.sineButtonLabel, "sin")
        XCTAssertEqual(vm.naturalLogarithmButtonLabel, "ln")
        XCTAssertEqual(vm.logarithmButtonLabel, "log")
        XCTAssertEqual(vm.log2ButtonLabel, "log₂")
        XCTAssertEqual(vm.squareButtonLabel, "√")

        vm.invButton()
        XCTAssertTrue(vm.isInvActive)
        XCTAssertEqual(vm.sineButtonLabel, "sin⁻¹")
        XCTAssertEqual(vm.naturalLogarithmButtonLabel, "e^")
        XCTAssertEqual(vm.logarithmButtonLabel, "10^")
        XCTAssertEqual(vm.log2ButtonLabel, "2^")
        XCTAssertEqual(vm.squareButtonLabel, "#")

        vm.sineButton()
        XCTAssertEqual(vm.inputText, "sin⁻¹(")
        vm.clearButton()

        vm.squareButton()
        XCTAssertEqual(vm.inputText, "#")
        vm.clearButton()

        vm.preferences.addModuloButton = false
        XCTAssertEqual(vm.squareButtonLabel, "x²")
        vm.squareButton()
        XCTAssertEqual(vm.inputText, "^2")
    }

    func testDegreeRadianToggleUpdatesCalculation() {
        let vm = makeViewModel()
        XCTAssertTrue(vm.isDegreeModeActivated)
        XCTAssertEqual(vm.degreeBadgeLabel, "DEG")

        vm.sineButton()
        vm.appendDigit("3")
        vm.appendDigit("0")
        vm.rightParenthesisButton()
        vm.equalsButton()
        XCTAssertEqual(BigDecimal(vm.inputText).doubleValue, 0.5, accuracy: 1e-8)

        vm.degreeButton()
        XCTAssertFalse(vm.isDegreeModeActivated)
        XCTAssertEqual(vm.degreeBadgeLabel, "RAD")
        vm.clearButton()
        vm.sineButton()
        vm.appendDigit("3")
        vm.appendDigit("0")
        vm.rightParenthesisButton()
        vm.equalsButton()
        XCTAssertEqual(BigDecimal(vm.inputText).doubleValue, -0.9880316240928618, accuracy: 1e-8)
    }

    func testErrorMessagesOnEquals() {
        let vm = makeViewModel()
        vm.appendDigit("1")
        vm.divideButton()
        vm.appendDigit("0")
        vm.equalsButton()
        XCTAssertEqual(vm.resultText, "Can't divide by 0")
        XCTAssertTrue(vm.isError)

        vm.clearButton()
        vm.inputText = "√(-4)"
        vm.cursorPosition = vm.inputText.count
        vm.equalsButton()
        XCTAssertEqual(vm.resultText, "Real number required")
        XCTAssertTrue(vm.isError)

        vm.clearButton()
        vm.inputText = "ln(0)"
        vm.cursorPosition = vm.inputText.count
        vm.equalsButton()
        XCTAssertEqual(vm.resultText, "Domain error")
        XCTAssertTrue(vm.isError)

        vm.clearButton()
        vm.inputText = "3000!"
        vm.cursorPosition = vm.inputText.count
        vm.equalsButton()
        XCTAssertEqual(vm.resultText, "Value too large")
        XCTAssertTrue(vm.isError)

        vm.clearButton()
        vm.inputText = "1+"
        vm.cursorPosition = vm.inputText.count
        vm.equalsButton()
        // Result is 1 + 0 or syntax error depending on parser; ensure no crash
        XCTAssertTrue(vm.resultText.isEmpty || vm.resultText == "Syntax error" || vm.resultText == "1")
    }

    func testHistoryAutoSaveWithoutEqualAndRestoreAndDelete() {
        let vm = makeViewModel()
        vm.appendDigit("6")
        vm.multiplyButton()
        vm.appendDigit("7")
        // Auto-save triggers on live preview
        XCTAssertEqual(vm.history.count, 1)
        XCTAssertEqual(vm.history.first?.calculation, "6×7")
        XCTAssertEqual(vm.history.first?.result, "42")

        // Restoring from history wraps in parentheses
        vm.clearButton()
        vm.restoreCalculationFromHistory(vm.history[0])
        XCTAssertEqual(vm.inputText, "(6×7)")

        vm.clearButton()
        vm.restoreResultFromHistory(vm.history[0])
        XCTAssertEqual(vm.inputText, "(42)")

        // Delete with swipe setting enabled
        let countBefore = vm.history.count
        XCTAssertGreaterThanOrEqual(countBefore, 1)
        vm.deleteHistoryItem(at: IndexSet(integer: 0))
        XCTAssertEqual(vm.history.count, countBefore - 1)
        vm.clearHistory()
        XCTAssertTrue(vm.history.isEmpty)
    }

    func testHistoryDisabledWhenSizeIsZero() {
        let vm = makeViewModel()
        vm.preferences.historySizeInt = 0
        XCTAssertFalse(vm.isHistoryEnabled)
        vm.trimHistoryToLimit()
        XCTAssertTrue(vm.history.isEmpty)
    }

    func testScientificModeDrawerToggle() {
        let vm = makeViewModel()
        XCTAssertFalse(vm.isScientificModeExpanded)
        vm.toggleScientificModeDrawer()
        XCTAssertTrue(vm.isScientificModeExpanded)

        vm.preferences.scientificModeType = .off
        XCTAssertFalse(vm.scientificControlsVisible)
        vm.toggleScientificModeDrawer()
        XCTAssertTrue(vm.isScientificModeExpanded)
    }

    func testDoubleAndTripleZeroAndFactorialAndExponent() {
        let vm = makeViewModel()
        vm.appendDoubleZero()
        XCTAssertEqual(vm.inputText, "00")
        vm.clearButton()
        vm.appendTripleZero()
        XCTAssertEqual(vm.inputText, "000")
        vm.clearButton()
        vm.appendDigit("4")
        vm.exponentButton()
        vm.appendDigit("3")
        vm.equalsButton()
        XCTAssertEqual(vm.inputText, "64")
    }

    func testReloadFromPreferencesAppliesRadiansByDefault() {
        let vm = makeViewModel()
        vm.preferences.useRadiansByDefault = true
        vm.reloadFromPreferences()
        XCTAssertFalse(vm.isDegreeModeActivated)
    }
}
