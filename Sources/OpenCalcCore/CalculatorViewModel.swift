// SPDX-License-Identifier: GPL-3.0-only
// CalculatorViewModel.swift - State management & calculator UI logic ported from MainActivity.kt

import Foundation
import SwiftUI

@MainActor
public final class CalculatorViewModel: ObservableObject {

    // MARK: - Published UI State

    @Published public var inputText: String = ""
    @Published public var cursorPosition: Int = 0
    @Published public var resultText: String = ""
    @Published public var isError: Bool = false
    @Published public var isDegreeModeActivated: Bool = true
    @Published public var isInvActive: Bool = false
    @Published public var isScientificModeExpanded: Bool = false
    @Published public var isHistoryExpanded: Bool = false
    @Published public var history: [HistoryItem] = []
    @Published public var hapticPulse: Int = 0
    @Published public var lastCopiedToast: String? = nil
    @Published public var showMenuSheet: Bool = false

    // MARK: - Dependencies

    public let preferences: AppPreferences
    private let expression: Expression
    private let calculator: Calculator
    private var historyStore: HistoryStore

    // MARK: - Internal State (mirrors MainActivity.kt)

    private var calculationResult: BigDecimal = .zero
    private var lastState: Calculator.State = .init()
    private var isEqualLastAction: Bool = false
    private var isStillSameCalculationAutoSave: Bool = false
    private var lastHistoryElementId: String = ""
    private var lastErrorStatusOld: Bool = false

    // MARK: - Initialization

    public init(preferences: AppPreferences = AppPreferences()) {
        self.preferences = preferences
        self.expression = Expression()
        self.calculator = Calculator(numberPrecisionDecimal: preferences.numberPrecisionInt)
        self.historyStore = HistoryStore(defaults: preferences.defaults)
        self.isDegreeModeActivated = !preferences.useRadiansByDefault
        self.history = preferences.getHistory()
        configureInitialState()
    }

    private func configureInitialState() {
        switch preferences.scientificModeType {
        case .active:
            isScientificModeExpanded = true
        case .notActive, .off:
            isScientificModeExpanded = false
        }
        if preferences.historySizeInt > 0 {
            _ = trimHistoryToLimit()
        }
    }

    // MARK: - Computed Properties

    public var decimalSeparatorSymbol: String {
        "."
    }

    public var groupingSeparatorSymbol: String {
        ","
    }

    public var numberingSystem: NumberingSystem {
        preferences.numberingSystemEnum
    }

    public var numberPrecision: Int {
        preferences.numberPrecisionInt
    }

    public var historySize: Int {
        preferences.historySizeInt
    }

    public var isHistoryEnabled: Bool {
        historySize != 0
    }

    public var scientificModeType: ScientificModeType {
        preferences.scientificModeType
    }

    public var scientificControlsVisible: Bool {
        scientificModeType != .off
    }

    public var splitParenthesisButton: Bool {
        preferences.splitParenthesisButton
    }

    public var moveBackButtonLeft: Bool {
        preferences.moveBackButtonLeft
    }

    public var preventPhoneFromSleepingMode: Bool {
        preferences.preventPhoneFromSleepingMode
    }

    public var degreeBadgeLabel: String {
        isDegreeModeActivated ? "DEG" : "RAD"
    }

    public var degreeButtonLabel: String {
        isDegreeModeActivated ? "RAD" : "DEG"
    }

    public var squareButtonLabel: String {
        if !isInvActive {
            return "√"
        } else {
            return preferences.addModuloButton ? "#" : "x²"
        }
    }

    public var sineButtonLabel: String { isInvActive ? "sin⁻¹" : "sin" }
    public var cosineButtonLabel: String { isInvActive ? "cos⁻¹" : "cos" }
    public var tangentButtonLabel: String { isInvActive ? "tan⁻¹" : "tan" }
    public var naturalLogarithmButtonLabel: String { isInvActive ? "e^" : "ln" }
    public var logarithmButtonLabel: String { isInvActive ? "10^" : "log" }
    public var log2ButtonLabel: String { isInvActive ? "2^" : "log₂" }

    public var canCollapseScientificRows: Bool {
        isScientificModeExpanded
    }

    public var keypadClearVisible: Bool {
        !preferences.splitParenthesisButton
    }

    // MARK: - Haptic & Lifecycle

    public func triggerHapticIfEnabled() {
        if preferences.vibrationMode {
            hapticPulse += 1
        }
    }

    // MARK: - Display Formatting & Input Insertion

    public func updateInputDisplay() {
        let formatted = NumberFormatter.format(
            text: inputText,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol,
            numberingSystem: numberingSystem
        )
        let clampedCursor = min(max(cursorPosition, 0), formatted.count)
        inputText = formatted
        cursorPosition = clampedCursor
    }

    public func updateDisplay(value: String, cursor: Int? = nil) {
        let currentCursor = min(max(cursor ?? cursorPosition, 0), inputText.count)
        cursorPosition = currentCursor
        let valueNoSeparators = value.replacingOccurrences(of: groupingSeparatorSymbol, with: "")
        let isValueInt = Int(valueNoSeparators) != nil

        if isEqualLastAction {
            if isValueInt || value == decimalSeparatorSymbol {
                inputText = ""
                cursorPosition = 0
            } else {
                cursorPosition = inputText.count
            }
            isEqualLastAction = false
        }

        triggerHapticIfEnabled()

        let formerValue = inputText
        let safeCursor = min(max(cursorPosition, 0), formerValue.count)
        let leftValue = substring(formerValue, from: 0, to: safeCursor)
        let leftValueFormatted = NumberFormatter.format(
            text: leftValue,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol,
            numberingSystem: numberingSystem
        )
        let rightValue = substring(formerValue, from: safeCursor, to: formerValue.count)
        let newValue = leftValue + value + rightValue
        let newValueFormatted = NumberFormatter.format(
            text: newValue,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol,
            numberingSystem: numberingSystem
        )

        inputText = newValueFormatted

        if isValueInt {
            let cursorOffset = newValueFormatted.count - newValue.count
            cursorPosition = min(safeCursor + value.count + cursorOffset, newValueFormatted.count)
        } else {
            let desiredCursor = leftValueFormatted.count + value.count
            cursorPosition = max(0, min(desiredCursor, newValueFormatted.count))
        }

        updateResultDisplay()
    }

    // MARK: - Digit & Decimal Input

    public func appendDigit(_ digit: String) {
        updateDisplay(value: digit)
    }

    public func appendZero() {
        updateDisplay(value: "0")
    }

    public func appendDoubleZero() {
        updateDisplay(value: "00")
    }

    public func appendTripleZero() {
        updateDisplay(value: "000")
    }

    public func pointButton() {
        let pos = min(max(cursorPosition, 0), inputText.count)
        var currentNumber = ""
        if !inputText.isEmpty {
            var startPosition = 0
            var endPosition = 0
            if pos > 0 {
                startPosition = pos
                while startPosition > 0 {
                    let prev = charAt(inputText, startPosition - 1)
                    let prevStr = String(prev)
                    if isDigit(prev) || prevStr == decimalSeparatorSymbol || prevStr == groupingSeparatorSymbol {
                        startPosition -= 1
                    } else {
                        break
                    }
                }
            }
            if pos == inputText.count {
                endPosition = inputText.count
            }
            if pos < inputText.count {
                endPosition = pos != 0 ? pos : 0
                while endPosition < inputText.count {
                    let cur = charAt(inputText, endPosition)
                    let curStr = String(cur)
                    if isDigit(cur) || curStr == decimalSeparatorSymbol || curStr == groupingSeparatorSymbol {
                        endPosition += 1
                    } else {
                        break
                    }
                }
            }
            currentNumber = substring(inputText, from: startPosition, to: endPosition)
        }
        if !currentNumber.contains(decimalSeparatorSymbol) {
            updateDisplay(value: decimalSeparatorSymbol)
        }
    }

    // MARK: - Operators & Symbol Validation

    public func addButton() { addSymbol("+") }
    public func subtractButton() { addSymbol("-") }
    public func divideButton() { addSymbol("÷") }
    public func multiplyButton() { addSymbol("×") }
    public func exponentButton() { addSymbol("^") }
    public func factorialButton() { addSymbol("!") }
    public func percentButton() { addSymbol("%") }

    public func addSymbol(_ currentSymbol: String) {
        let textLength = inputText.count
        if textLength > 0 {
            let pos = min(max(cursorPosition, 0), textLength)
            let nextChar = (textLength - pos > 0) ? String(charAt(inputText, pos)) : "0"
            let previousChar = (pos > 0) ? String(charAt(inputText, pos - 1)) : "0"
            let prevSymbol = (pos > 1) ? String(charAt(inputText, pos - 2)) : "0"

            let isValidInsertion =
                currentSymbol != previousChar
                && currentSymbol != nextChar
                && previousChar != "√"
                && previousChar != decimalSeparatorSymbol
                && (previousChar != "(" || currentSymbol == "-")
                && (!("+-÷×".contains(prevSymbol)) || !("+-÷×".contains(previousChar)))

            if isValidInsertion {
                if "+-÷×^".contains(previousChar) {
                    triggerHapticIfEnabled()
                    let leftString = substring(inputText, from: 0, to: pos - 1)
                    let rightString = substring(inputText, from: pos, to: textLength)

                    if currentSymbol == "-" {
                        if "+-".contains(previousChar) {
                            inputText = leftString + currentSymbol + rightString
                            cursorPosition = pos
                        } else {
                            inputText = leftString + previousChar + currentSymbol + rightString
                            cursorPosition = pos + 1
                        }
                    } else if pos > 1 && charAt(inputText, pos - 2) != "(" {
                        inputText = leftString + currentSymbol + rightString
                        cursorPosition = pos
                    }
                    updateInputDisplay()
                    updateResultDisplay()
                } else if "+-÷×^%!".contains(nextChar) && currentSymbol != "%" {
                    triggerHapticIfEnabled()
                    let leftString = substring(inputText, from: 0, to: pos)
                    let rightString = substring(inputText, from: pos + 1, to: textLength)
                    if pos > 0 && previousChar != "(" {
                        inputText = leftString + currentSymbol + rightString
                        cursorPosition = pos + 1
                    } else if currentSymbol == "+" {
                        inputText = leftString + rightString
                        cursorPosition = pos
                    }
                    updateInputDisplay()
                    updateResultDisplay()
                } else if pos > 0 || (nextChar != "0" && currentSymbol == "-") {
                    updateDisplay(value: currentSymbol)
                } else {
                    triggerHapticIfEnabled()
                }
            } else {
                triggerHapticIfEnabled()
            }
        } else {
            if currentSymbol == "-" {
                updateDisplay(value: currentSymbol)
            } else {
                triggerHapticIfEnabled()
            }
        }
    }

    // MARK: - Scientific & Function Buttons

    public func sineButton() {
        updateDisplay(value: isInvActive ? "sin⁻¹(" : "sin(")
    }

    public func cosineButton() {
        updateDisplay(value: isInvActive ? "cos⁻¹(" : "cos(")
    }

    public func tangentButton() {
        updateDisplay(value: isInvActive ? "tan⁻¹(" : "tan(")
    }

    public func eButton() {
        updateDisplay(value: "e")
    }

    public func naturalLogarithmButton() {
        updateDisplay(value: isInvActive ? "exp(" : "ln(")
    }

    public func logarithmButton() {
        updateDisplay(value: isInvActive ? "10^" : "log(")
    }

    public func log2Button() {
        updateDisplay(value: isInvActive ? "2^" : "log₂(")
    }

    public func piButton() {
        updateDisplay(value: "π")
    }

    public func squareButton() {
        if !isInvActive {
            updateDisplay(value: "√")
        } else {
            if preferences.addModuloButton {
                updateDisplay(value: "#")
            } else {
                updateDisplay(value: "^2")
            }
        }
    }

    public func degreeButton() {
        triggerHapticIfEnabled()
        toggleDegreeMode()
        updateResultDisplay()
    }

    public func toggleDegreeMode() {
        isDegreeModeActivated.toggle()
    }

    public func invButton() {
        triggerHapticIfEnabled()
        isInvActive.toggle()
    }

    public func scientistModeSwitchButton() {
        triggerHapticIfEnabled()
        toggleScientificModeDrawer()
    }

    public func toggleScientificModeDrawer() {
        if scientificModeType == .off {
            return
        }
        isScientificModeExpanded.toggle()
    }

    // MARK: - Parentheses

    public func leftParenthesisButton() {
        updateDisplay(value: "(")
    }

    public func rightParenthesisButton() {
        updateDisplay(value: ")")
    }

    public func parenthesesButton() {
        let pos = min(max(cursorPosition, 0), inputText.count)
        let textLength = inputText.count
        var openParentheses = 0
        var closeParentheses = 0

        for i in 0..<pos {
            let c = charAt(inputText, i)
            if c == "(" { openParentheses += 1 }
            if c == ")" { closeParentheses += 1 }
        }

        let nextCharIsOp = textLength > pos && "×÷+-^".contains(charAt(inputText, pos))
        let prevChar = pos > 0 ? charAt(inputText, pos - 1) : "("
        let shouldOpen = !nextCharIsOp
            && (openParentheses == closeParentheses || prevChar == "(" || "×÷+-^".contains(prevChar))

        if shouldOpen {
            updateDisplay(value: "(")
        } else {
            updateDisplay(value: ")")
        }
    }

    // MARK: - Clear & Backspace

    public func clearButton() {
        triggerHapticIfEnabled()
        inputText = ""
        cursorPosition = 0
        resultText = ""
        isError = false
        lastErrorStatusOld = false
        isStillSameCalculationAutoSave = false
        isEqualLastAction = false
    }

    public func longPressBackspaceClear() {
        clearButton()
    }

    public func backspaceButton() {
        triggerHapticIfEnabled()

        var pos = min(max(cursorPosition, 0), inputText.count)
        let textLength = inputText.count
        var newValue = ""
        var isFunction = false
        var isDecimal = false
        var functionLength = 0

        if isEqualLastAction {
            pos = textLength
        }

        guard pos != 0 && textLength != 0 else { return }

        let functionsList = ["cos⁻¹(", "sin⁻¹(", "tan⁻¹(", "cos(", "sin(", "tan(", "ln(", "log(", "log₂(", "exp("]
        let leftPart = substring(inputText, from: 0, to: pos)
        for function in functionsList {
            if leftPart.hasSuffix(function) {
                let before = substring(inputText, from: 0, to: pos - function.count)
                let after = substring(inputText, from: pos, to: textLength)
                newValue = before + after
                isFunction = true
                functionLength = function.count - 1
                break
            }
        }

        if !isFunction {
            let leftPartWithoutSpaces = leftPart.replacingOccurrences(of: groupingSeparatorSymbol, with: "")
            functionLength = leftPart.count - leftPartWithoutSpaces.count
            let truncatedLeft = leftPartWithoutSpaces.isEmpty ? "" : String(leftPartWithoutSpaces.dropLast())
            let rightPart = substring(inputText, from: pos, to: textLength)
            newValue = truncatedLeft + rightPart
            isDecimal = charAt(inputText, pos - 1) == Character(decimalSeparatorSymbol)
        }

        var rightSideCommas = 0
        if isDecimal {
            let oldString = inputText
            var immediateRightDigits = 0
            var index = pos
            while index < textLength && isDigit(charAt(oldString, index)) {
                index += 1
                immediateRightDigits += 1
            }
            if immediateRightDigits > 3 {
                rightSideCommas = immediateRightDigits / 3
            }
        }

        let newValueFormatted = NumberFormatter.format(
            text: newValue,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol,
            numberingSystem: numberingSystem
        )
        var cursorOffset = newValueFormatted.count - newValue.count - rightSideCommas
        if cursorOffset < 0 { cursorOffset = 0 }

        inputText = newValueFormatted
        let computedCursor = pos - 1 + cursorOffset - functionLength
        cursorPosition = max(0, min(computedCursor > 0 ? computedCursor : 0, newValueFormatted.count))
        isEqualLastAction = false

        updateResultDisplay()
    }

    // MARK: - Live Preview, Rounding & Equals

    public func roundResult(_ result: BigDecimal) -> BigDecimal {
        let precision = preferences.numberPrecisionInt
        var newResult = result.setScale(precision, roundingMode: .halfEven)
        if preferences.numberIntoScientificNotation
            && (newResult >= BigDecimal(9999) || newResult <= BigDecimal(0.1)) {
            let sciString = String(format: "%.4g", result.doubleValue)
            newResult = BigDecimal(sciString)
        }

        let tempResult = newResult.description
            .replacingOccurrences(of: "E-", with: "")
            .replacingOccurrences(of: "E", with: "")
        let allCharsEqualToZero = tempResult.allSatisfy { $0 == "0" }
        if allCharsEqualToZero || newResult.description.hasPrefix("0E") {
            return .zero
        }
        return newResult
    }

    public func updateResultDisplay() {
        setErrorColor(false)
        let calc = inputText
        guard !calc.isEmpty else {
            resultText = ""
            return
        }

        var state = Calculator.State()
        let cleaned = expression.getCleanExpression(
            calculation: calc,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol,
            state: &state
        )
        let calcInstance = Calculator(numberPrecisionDecimal: preferences.numberPrecisionInt)
        let rawResult = calcInstance.evaluate(
            equation: cleaned,
            isDegreeModeActivated: isDegreeModeActivated,
            state: &state
        )
        lastState = state
        calculationResult = rawResult

        if !state.hasError {
            calculationResult = roundResult(rawResult)
            var formattedResult = formatResultString(calculationResult)
            if !preferences.numberIntoScientificNotation
                || !(calculationResult >= BigDecimal(9999) || calculationResult <= BigDecimal(0.1)) {
                formattedResult = formatResultString(calculationResult)
            }

            if formattedResult != calc {
                resultText = formattedResult
            } else {
                resultText = ""
            }

            if preferences.autoSaveCalculationWithoutEqualButton && calc != formattedResult {
                autoSaveHistoryEntry(calculation: calc, formattedResult: formattedResult)
            }
        } else {
            if state.isInfinity && !state.divisionByZero && !state.domainError && !state.requireRealNumber {
                resultText = state.lastResultNegative ? "-Infinity" : "Value too large"
            } else {
                resultText = ""
            }
        }
    }

    private func formatResultString(_ value: BigDecimal) -> String {
        let resultString = value.description
        var formattedResult = NumberFormatter.format(
            text: resultString.replacingOccurrences(of: ".", with: decimalSeparatorSymbol),
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol,
            numberingSystem: numberingSystem
        )

        if !preferences.numberIntoScientificNotation
            || !(value >= BigDecimal(9999) || value <= BigDecimal(0.1)) {
            let parts = resultString.components(separatedBy: ".")
            if parts.count > 1 {
                let afterDecimal = parts[1].trimmingCharacters(in: CharacterSet(charactersIn: "0"))
                let withoutZeros = afterDecimal.isEmpty ? parts[0] : "\(parts[0]).\(afterDecimal)"
                formattedResult = NumberFormatter.format(
                    text: withoutZeros.replacingOccurrences(of: ".", with: decimalSeparatorSymbol),
                    decimalSeparatorSymbol: decimalSeparatorSymbol,
                    groupingSeparatorSymbol: groupingSeparatorSymbol,
                    numberingSystem: numberingSystem
                )
            }
        }
        return formattedResult
    }

    private func autoSaveHistoryEntry(calculation: String, formattedResult: String) {
        var list = preferences.getHistory()
        if isStillSameCalculationAutoSave {
            if var existing = preferences.getHistoryElement(id: lastHistoryElementId) {
                existing.calculation = calculation
                existing.result = formattedResult
                existing.time = String(currentTimeMillis())
                preferences.updateHistoryElement(existing)
                if let idx = list.firstIndex(where: { $0.id == lastHistoryElementId }) {
                    list[idx] = existing
                }
                history = list
            }
        } else {
            let now = String(currentTimeMillis())
            let itemId = UUID().uuidString
            let item = HistoryItem(calculation: calculation, result: formattedResult, time: now, id: itemId)
            list.append(item)
            lastHistoryElementId = itemId
            isStillSameCalculationAutoSave = true
            preferences.saveHistory(list)
            history = preferences.getHistory()
            trimHistoryToLimit()
        }
    }

    public func equalsButton() {
        triggerHapticIfEnabled()
        let calc = inputText
        guard !calc.isEmpty else {
            resultText = ""
            return
        }

        // Evaluate fresh in case state isn't populated yet
        var state = Calculator.State()
        let cleaned = expression.getCleanExpression(
            calculation: calc,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol,
            state: &state
        )
        let calcInstance = Calculator(numberPrecisionDecimal: preferences.numberPrecisionInt)
        let rawResult = calcInstance.evaluate(
            equation: cleaned,
            isDegreeModeActivated: isDegreeModeActivated,
            state: &state
        )
        lastState = state

        if !state.hasError {
            calculationResult = roundResult(rawResult)
            let formattedResult = formatResultString(calculationResult)

            inputText = formattedResult
            cursorPosition = inputText.count
            resultText = ""
            setErrorColor(false)

            if calc != formattedResult {
                var list = preferences.getHistory()
                isStillSameCalculationAutoSave = false
                if list.isEmpty || list.last?.calculation != calc {
                    let now = String(currentTimeMillis())
                    let itemId = UUID().uuidString
                    let item = HistoryItem(calculation: calc, result: formattedResult, time: now, id: itemId)
                    list.append(item)
                    preferences.saveHistory(list)
                    lastHistoryElementId = itemId
                    history = preferences.getHistory()
                    trimHistoryToLimit()
                }
            }
            isEqualLastAction = true
        } else {
            if state.syntaxError {
                setErrorColor(true)
                resultText = CalculatorError.syntaxError.message
            } else if state.domainError {
                setErrorColor(true)
                resultText = CalculatorError.domainError.message
            } else if state.requireRealNumber {
                setErrorColor(true)
                resultText = CalculatorError.requireRealNumber.message
            } else if state.divisionByZero {
                setErrorColor(true)
                resultText = CalculatorError.divisionByZero.message
            } else if state.isInfinity {
                setErrorColor(true)
                resultText = state.lastResultNegative ? "-Infinity" : CalculatorError.infinity.message
            } else {
                resultText = formatResultString(calculationResult)
                isEqualLastAction = true
            }
        }
    }

    private func setErrorColor(_ status: Bool) {
        isError = status
        lastErrorStatusOld = status
    }

    // MARK: - History Management

    public func reloadHistory() {
        history = preferences.getHistory()
    }

    public func reloadFromPreferences() {
        numberPrecCheck(reload: true)
        isDegreeModeActivated = !preferences.useRadiansByDefault
        updateInputDisplay()
        updateResultDisplay()
        trimHistoryToLimit()
        switch preferences.scientificModeType {
        case .active:
            isScientificModeExpanded = true
        case .notActive:
            isScientificModeExpanded = false
        case .off:
            isScientificModeExpanded = false
        }
    }

    private func numberPrecCheck(reload: Bool) {
        _ = reload
    }

    public func insertHistoryValue(_ rawValue: String) {
        let wrapped = wrapInParentheses(rawValue)
        updateDisplay(value: wrapped)
    }

    public func restoreCalculationFromHistory(_ item: HistoryItem) {
        insertHistoryValue(item.calculation)
    }

    public func restoreResultFromHistory(_ item: HistoryItem) {
        insertHistoryValue(item.result)
    }

    public func deleteHistoryItem(at offsets: IndexSet) {
        guard preferences.deleteHistoryOnSwipe else { return }
        var current = history
        for idx in offsets.sorted(by: >) where current.indices.contains(idx) {
            let element = current[idx]
            if !element.time.isEmpty, idx + 1 < current.count, current[idx + 1].time.isEmpty {
                current[idx + 1].time = element.time
            }
            current.remove(at: idx)
        }
        history = current
        preferences.saveHistory(current)
    }

    public func deleteHistoryItem(id: String) {
        guard preferences.deleteHistoryOnSwipe else { return }
        guard let idx = history.firstIndex(where: { $0.id == id }) else { return }
        deleteHistoryItem(at: IndexSet(integer: idx))
    }

    public func clearHistory() {
        preferences.saveHistory([])
        history = []
    }

    @discardableResult
    public func trimHistoryToLimit() -> [HistoryItem] {
        let maxSize = preferences.historySizeInt
        var list = preferences.getHistory()
        if maxSize >= 0 {
            var changed = false
            while list.count > maxSize {
                list.removeFirst()
                changed = true
            }
            if changed {
                preferences.saveHistory(list)
            }
        }
        history = list
        return list
    }

    public func wrappedCopyValue(_ value: String, label: String) {
        _ = label
        lastCopiedToast = value
    }

    // MARK: - Helpers

    private func wrapInParentheses(_ string: String) -> String {
        guard !string.isEmpty else { return "()" }
        if string.first != "(" || string.last != ")" {
            return "(\(string))"
        }
        return string
    }

    private func currentTimeMillis() -> Int64 {
        Int64(Date().timeIntervalSince1970 * 1000.0)
    }

    private func charAt(_ s: String, _ index: Int) -> Character {
        let idx = s.index(s.startIndex, offsetBy: index)
        return s[idx]
    }

    private func substring(_ s: String, from: Int, to: Int) -> String {
        guard from < to else { return "" }
        let startIdx = s.index(s.startIndex, offsetBy: from)
        let endIdx = s.index(s.startIndex, offsetBy: to)
        return String(s[startIdx..<endIdx])
    }

    private func isDigit(_ c: Character) -> Bool {
        c >= "0" && c <= "9"
    }
}
