// SPDX-License-Identifier: GPL-3.0-only
// Expression.swift - Expression preprocessor and cleaner ported from OpenCalc

import Foundation

public final class Expression {

    public init() {}

    public func getCleanExpression(
        calculation: String,
        decimalSeparatorSymbol: String = ".",
        groupingSeparatorSymbol: String = ","
    ) -> String {
        var state = Calculator.State()
        return getCleanExpression(
            calculation: calculation,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol,
            state: &state
        )
    }

    public func getCleanExpression(
        calculation: String,
        decimalSeparatorSymbol: String = ".",
        groupingSeparatorSymbol: String = ",",
        state: inout Calculator.State
    ) -> String {
        var cleanCalculation = replaceSymbolsFromCalculation(
            calculation: calculation,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol
        )
        cleanCalculation = addMultiply(calculation: cleanCalculation)
        if cleanCalculation.contains("√") {
            cleanCalculation = formatSquare(calculation: cleanCalculation)
        }
        if cleanCalculation.contains("%") {
            cleanCalculation = getPercentString(calculation: cleanCalculation, state: &state)
            cleanCalculation = cleanCalculation.replacingOccurrences(of: "%", with: "/100")
        }
        if cleanCalculation.contains("!") {
            cleanCalculation = formatFactorial(calculation: cleanCalculation, state: &state)
        }
        cleanCalculation = addParenthesis(calculation: cleanCalculation, state: &state)
        return cleanCalculation
    }

    public func replaceSymbolsFromCalculation(
        calculation: String,
        decimalSeparatorSymbol: String,
        groupingSeparatorSymbol: String
    ) -> String {
        var calculation2 = calculation
        calculation2 = calculation2.replacingOccurrences(of: "×", with: "*")
        calculation2 = calculation2.replacingOccurrences(of: "÷", with: "/")
        calculation2 = calculation2.replacingOccurrences(of: "log₂(", with: "logtwo(")
        calculation2 = calculation2.replacingOccurrences(of: "log(", with: "logten(")
        calculation2 = calculation2.replacingOccurrences(of: "E", with: "*10^")
        calculation2 = calculation2.replacingOccurrences(of: "exp", with: "xp")
        calculation2 = calculation2.replacingOccurrences(of: "cos⁻¹", with: "arcco")
        calculation2 = calculation2.replacingOccurrences(of: "sin⁻¹", with: "arcsi")
        calculation2 = calculation2.replacingOccurrences(of: "tan⁻¹", with: "arcta")
        if !groupingSeparatorSymbol.isEmpty {
            calculation2 = calculation2.replacingOccurrences(of: groupingSeparatorSymbol, with: "")
        }
        if !decimalSeparatorSymbol.isEmpty && decimalSeparatorSymbol != "." {
            calculation2 = calculation2.replacingOccurrences(of: decimalSeparatorSymbol, with: ".")
        }
        return calculation2
    }

    public func getPercentString(
        calculation: String,
        state: inout Calculator.State
    ) -> String {
        var result = calculation
        var i = 0
        var parenthesisLevel = 0
        var subexpressionStart = -1
        var processedIndices = Set<Int>()
        let opChars: [Character] = ["+", "-", "*", "/"]

        while i < result.count {
            let ch = result[result.index(result.startIndex, offsetBy: i)]
            switch ch {
            case "(":
                if parenthesisLevel == 0 {
                    subexpressionStart = i
                }
                parenthesisLevel += 1
            case ")":
                parenthesisLevel -= 1
                if parenthesisLevel == 0 && subexpressionStart >= 0 {
                    let subStart = result.index(result.startIndex, offsetBy: subexpressionStart + 1)
                    let subEnd = result.index(result.startIndex, offsetBy: i)
                    let subexpression = String(result[subStart..<subEnd])
                    if subexpression.contains("%") {
                        let processedSubexpression = getPercentString(calculation: subexpression, state: &state)
                        let prefixEnd = result.index(result.startIndex, offsetBy: subexpressionStart + 1)
                        let suffixStart = result.index(result.startIndex, offsetBy: i)
                        result = String(result[..<prefixEnd]) + processedSubexpression + String(result[suffixStart...])
                        i = 0
                        processedIndices.removeAll()
                        continue
                    }
                    subexpressionStart = -1
                } else if parenthesisLevel < 0 {
                    state.syntaxError = true
                    return result
                }
            case "%":
                if parenthesisLevel == 0 && !processedIndices.contains(i) {
                    processedIndices.insert(i)
                    if i > 0 && charAt(result, i - 1) == "!" {
                        var j = i - 2
                        while j >= 0 && (isDigit(charAt(result, j)) || charAt(result, j) == ".") {
                            j -= 1
                        }
                        let factorialBase = substring(result, from: j + 1, to: i - 1)
                        if factorialBase.isEmpty {
                            state.syntaxError = true
                            return result
                        }
                        let prefixThroughJ = substring(result, from: 0, to: j + 1)
                        let operatorPos = lastIndexOfAny(prefixThroughJ, chars: opChars)
                        let suffix = substring(result, from: i + 1, to: result.count)
                        let prefixKeep = substring(result, from: 0, to: j + 1)
                        if operatorPos < 0 {
                            result = prefixKeep + "((\(factorialBase)!)/100)" + suffix
                        } else if charAt(result, operatorPos) == "*" || charAt(result, operatorPos) == "/" {
                            let p = substring(result, from: 0, to: operatorPos + 1)
                            result = p + "((\(factorialBase)!)/100)" + suffix
                        } else {
                            let base = substring(result, from: 0, to: operatorPos).trimmingCharacters(in: .whitespaces)
                            if base.isEmpty {
                                state.syntaxError = true
                                return result
                            }
                            let op = charAt(result, operatorPos)
                            result = "\(base)\(op)\(base)*((\(factorialBase)!)/100)" + suffix
                        }
                        i = 0
                        continue
                    } else if i > 0 && charAt(result, i - 1) == ")" {
                        var j = i - 2
                        var level = 1
                        while j >= 0 {
                            let c = charAt(result, j)
                            if c == ")" { level += 1 }
                            else if c == "(" { level -= 1 }
                            if level == 0 { break }
                            j -= 1
                        }
                        if level != 0 || j <= 0 {
                            state.syntaxError = true
                            return result
                        }
                        let subexpression = substring(result, from: j + 1, to: i - 1)
                        let prefix = substring(result, from: 0, to: j)
                        let operatorPos = lastIndexOfAny(prefix, chars: opChars)
                        let suffix = substring(result, from: i + 1, to: result.count)
                        if operatorPos < 0 {
                            result = prefix + "((\(subexpression))/100)" + suffix
                        } else if charAt(result, operatorPos) == "*" || charAt(result, operatorPos) == "/" {
                            let p = substring(result, from: 0, to: operatorPos + 1)
                            result = p + "((\(subexpression))/100)" + suffix
                        } else {
                            let base = substring(result, from: 0, to: operatorPos).trimmingCharacters(in: .whitespaces)
                            if base.isEmpty {
                                state.syntaxError = true
                                return result
                            }
                            let op = charAt(result, operatorPos)
                            result = "\(base)\(op)\(base)*((\(subexpression))/100)" + suffix
                        }
                        i = 0
                        continue
                    } else {
                        var start = i - 1
                        while start >= 0 && (isDigit(charAt(result, start)) || charAt(result, start) == ".") {
                            start -= 1
                        }
                        let prefix = substring(result, from: 0, to: start + 1)
                        let operatorPos = lastIndexOfAny(prefix, chars: opChars)
                        let suffix = substring(result, from: i + 1, to: result.count)
                        if operatorPos < 0 {
                            let number = substring(result, from: start + 1, to: i)
                            if number.isEmpty {
                                state.syntaxError = true
                                return result
                            }
                            result = substring(result, from: 0, to: start + 1) + "(\(number)/100)" + suffix
                        } else if charAt(result, operatorPos) == "*" || charAt(result, operatorPos) == "/" {
                            let number = substring(result, from: operatorPos + 1, to: i)
                            if number.isEmpty {
                                state.syntaxError = true
                                return result
                            }
                            let p = substring(result, from: 0, to: operatorPos + 1)
                            result = p + "(\(number)/100)" + suffix
                        } else {
                            let base = substring(result, from: 0, to: operatorPos).trimmingCharacters(in: .whitespaces)
                            let number = substring(result, from: operatorPos + 1, to: i)
                            if base.isEmpty || number.isEmpty {
                                state.syntaxError = true
                                return result
                            }
                            let op = charAt(result, operatorPos)
                            result = "\(base)\(op)\(base)*(\(number)/100)" + suffix
                        }
                        i = 0
                        continue
                    }
                }
            default:
                break
            }
            i += 1
        }

        if parenthesisLevel != 0 {
            state.syntaxError = true
        }
        return result
    }

    public func addParenthesis(calculation: String) -> String {
        var state = Calculator.State()
        return addParenthesis(calculation: calculation, state: &state)
    }

    public func addParenthesis(calculation: String, state: inout Calculator.State) -> String {
        var cleanCalculation = calculation
        var openParentheses = 0
        var closeParentheses = 0

        for ch in calculation {
            if ch == "(" { openParentheses += 1 }
            if ch == ")" { closeParentheses += 1 }
        }
        if closeParentheses < openParentheses {
            cleanCalculation += String(repeating: ")", count: openParentheses - closeParentheses)
        }
        if closeParentheses > openParentheses {
            state.syntaxError = true
        }
        return cleanCalculation
    }

    public func addMultiply(calculation: String) -> String {
        var cleanCalculation = calculation
        var i = 0
        let functionsList = ["arcco", "arcsi", "arcta", "cos", "sin", "tan", "ln", "log", "xp"]

        while i < cleanCalculation.count {
            let c = charAt(cleanCalculation, i)
            if c == "(" {
                if i != 0 && ".e0123456789)".contains(charAt(cleanCalculation, i - 1)) {
                    cleanCalculation = insertChar(cleanCalculation, char: "*", at: i)
                }
            } else if c == ")" {
                if i + 1 < cleanCalculation.count && "0123456789(.".contains(charAt(cleanCalculation, i + 1)) {
                    cleanCalculation = insertChar(cleanCalculation, char: "*", at: i + 1)
                }
            } else if c == "!" {
                if i + 1 < cleanCalculation.count && "0123456789π(".contains(charAt(cleanCalculation, i + 1)) {
                    cleanCalculation = insertChar(cleanCalculation, char: "*", at: i + 1)
                }
            } else if c == "%" {
                if i + 1 < cleanCalculation.count && "0123456789π(".contains(charAt(cleanCalculation, i + 1)) {
                    cleanCalculation = insertChar(cleanCalculation, char: "*", at: i + 1)
                }
            } else if i - 1 >= 0 && c == "√" {
                if !"+-/*(".contains(charAt(cleanCalculation, i - 1)) {
                    cleanCalculation = insertChar(cleanCalculation, char: "*", at: i)
                }
            } else if c == "π" {
                if i + 1 < cleanCalculation.count && "0123456789(".contains(charAt(cleanCalculation, i + 1)) {
                    cleanCalculation = insertChar(cleanCalculation, char: "*", at: i + 1)
                }
                if i - 1 >= 0 && ".%πe0123456789)".contains(charAt(cleanCalculation, i - 1)) {
                    cleanCalculation = insertChar(cleanCalculation, char: "*", at: i)
                }
            } else if c == "e" {
                if i + 1 < cleanCalculation.count && "π0123456789(".contains(charAt(cleanCalculation, i + 1)) {
                    cleanCalculation = insertChar(cleanCalculation, char: "*", at: i + 1)
                }
                if i - 1 >= 0 && ".%πe0123456789)".contains(charAt(cleanCalculation, i - 1)) {
                    cleanCalculation = insertChar(cleanCalculation, char: "*", at: i)
                }
            } else {
                if i + 1 < cleanCalculation.count {
                    let text = substring(cleanCalculation, from: 0, to: i + 1)
                    for function in functionsList {
                        if text.hasSuffix(function) && text.count != function.count {
                            let precedingIndex = text.count - function.count - 1
                            let preceding = charAt(text, precedingIndex)
                            if !"+-/*(^".contains(preceding) {
                                let head = substring(cleanCalculation, from: 0, to: i - function.count + 1)
                                let tail = substring(cleanCalculation, from: i + 1, to: cleanCalculation.count)
                                cleanCalculation = head + "*" + function + tail
                                break
                            }
                        }
                    }
                }
            }
            i += 1
        }
        return cleanCalculation
    }

    public func formatSquare(calculation: String) -> String {
        var cleanCalculation = calculation
        var parenthesisOpened = 0
        var i = 0

        while i < cleanCalculation.count {
            if i < cleanCalculation.count - 1 {
                if parenthesisOpened > 0 {
                    let next = charAt(cleanCalculation, i + 1)
                    if "(*-/+^)".contains(next) {
                        cleanCalculation = insertChar(cleanCalculation, char: ")", at: i + 1)
                        parenthesisOpened -= 1
                    }
                }
                if charAt(cleanCalculation, i) == "√" && charAt(cleanCalculation, i + 1) != "(" {
                    cleanCalculation = insertChar(cleanCalculation, char: "(", at: i + 1)
                    parenthesisOpened += 1
                }
            }
            i += 1
        }

        cleanCalculation = cleanCalculation.replacingOccurrences(of: "√", with: "sqrt")
        return cleanCalculation
    }

    public func formatFactorial(calculation: String) -> String {
        var state = Calculator.State()
        return formatFactorial(calculation: calculation, state: &state)
    }

    public func formatFactorial(calculation: String, state: inout Calculator.State) -> String {
        var i = calculation.count - 1
        if i == 0 {
            state.syntaxError = true
            return ""
        }
        var cleanCalculation = calculation

        while i > 0 {
            var parenthesisOpened = 0
            if i < cleanCalculation.count && charAt(cleanCalculation, i) == "!" {
                if charAt(cleanCalculation, i - 1) == ")" {
                    cleanCalculation = replaceRange(cleanCalculation, with: "", start: i, end: i + 1)
                    var j = i
                    while j > 0 && j <= cleanCalculation.count {
                        let prev = charAt(cleanCalculation, j - 1)
                        if "*/+^".contains(prev) && parenthesisOpened == 0 {
                            break
                        }
                        if prev == ")" { parenthesisOpened += 1 }
                        if prev != ")" {
                            if prev == "(" { parenthesisOpened -= 1 }
                            if parenthesisOpened == 0 {
                                cleanCalculation = insertChar(cleanCalculation, char: "F", at: j - 1)
                                break
                            }
                        }
                        j -= 1
                    }
                } else {
                    let prefix = substring(cleanCalculation, from: 0, to: i)
                    let suffix = substring(cleanCalculation, from: i + 1, to: cleanCalculation.count)
                    cleanCalculation = prefix + ")" + suffix
                    let tmp = i
                    while i > 0 && i < cleanCalculation.count && !"()*-/+^".contains(charAt(cleanCalculation, i - 1)) {
                        let cur = charAt(cleanCalculation, i)
                        if cur == ")" { parenthesisOpened += 1 }
                        else if cur == "(" { parenthesisOpened -= 1 }

                        while i > 1
                            && (isDigit(charAt(cleanCalculation, i - 1)) || charAt(cleanCalculation, i - 1) == ".")
                            && !"()*-/+^".contains(charAt(cleanCalculation, i - 2)) {
                            i -= 1
                        }
                        if parenthesisOpened == 1 {
                            cleanCalculation = insertChar(cleanCalculation, char: "(", at: i - 1)
                            cleanCalculation = insertChar(cleanCalculation, char: "F", at: i - 1)
                        }
                        i -= 1
                    }
                    i = tmp
                }
            }
            i -= 1
        }

        cleanCalculation = cleanCalculation.replacingOccurrences(of: "F", with: "factorial")
        return cleanCalculation
    }

    // MARK: - String indexing helpers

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
        return c >= "0" && c <= "9"
    }

    private func lastIndexOfAny(_ s: String, chars: [Character]) -> Int {
        var idx = s.count - 1
        while idx >= 0 {
            let c = charAt(s, idx)
            if chars.contains(c) {
                return idx
            }
            idx -= 1
        }
        return -1
    }

    private func insertChar(_ s: String, char: Character, at index: Int) -> String {
        var result = s
        let idx = result.index(result.startIndex, offsetBy: index)
        result.insert(char, at: idx)
        return result
    }

    private func replaceRange(_ s: String, with replacement: String, start: Int, end: Int) -> String {
        let startIdx = s.index(s.startIndex, offsetBy: start)
        let endIdx = s.index(s.startIndex, offsetBy: end)
        return String(s[..<startIdx]) + replacement + String(s[endIdx...])
    }
}
