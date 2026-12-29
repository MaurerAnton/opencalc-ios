// SPDX-License-Identifier: GPL-3.0-only
// Calculator.swift - High-precision expression evaluator ported from OpenCalc

import Foundation

public enum CalculatorError: Equatable, Sendable {
    case divisionByZero
    case domainError
    case syntaxError
    case infinity
    case negativeInfinity
    case requireRealNumber

    public var message: String {
        switch self {
        case .divisionByZero:
            return "Can't divide by 0"
        case .domainError:
            return "Domain error"
        case .syntaxError:
            return "Syntax error"
        case .infinity, .negativeInfinity:
            return "Value too large"
        case .requireRealNumber:
            return "Real number required"
        }
    }
}

public final class Calculator {

    public struct State: Equatable, Sendable {
        public var divisionByZero: Bool = false
        public var domainError: Bool = false
        public var syntaxError: Bool = false
        public var isInfinity: Bool = false
        public var requireRealNumber: Bool = false
        public var lastResultNegative: Bool = false

        public var hasError: Bool {
            divisionByZero || domainError || syntaxError || isInfinity || requireRealNumber
        }

        public var primaryError: CalculatorError? {
            if syntaxError { return .syntaxError }
            if domainError { return .domainError }
            if requireRealNumber { return .requireRealNumber }
            if divisionByZero { return .divisionByZero }
            if isInfinity {
                return lastResultNegative ? .negativeInfinity : .infinity
            }
            return nil
        }

        public mutating func reset() {
            divisionByZero = false
            domainError = false
            syntaxError = false
            isInfinity = false
            requireRealNumber = false
            lastResultNegative = false
        }
    }

    private let numberPrecisionDecimal: Int

    public init(numberPrecisionDecimal: Int = 10) {
        self.numberPrecisionDecimal = numberPrecisionDecimal
    }

    public func evaluate(
        equation: String,
        isDegreeModeActivated: Bool,
        state: inout State
    ) -> BigDecimal {
        let parser = Parser(
            equation: equation,
            numberPrecisionDecimal: numberPrecisionDecimal,
            isDegreeModeActivated: isDegreeModeActivated,
            initialState: state,
            calculator: self
        )
        let result = parser.parse()
        state = parser.state
        return result
    }

    public func evaluate(
        equation: String,
        isDegreeModeActivated: Bool
    ) -> (value: BigDecimal, state: State) {
        var state = State()
        let value = evaluate(equation: equation, isDegreeModeActivated: isDegreeModeActivated, state: &state)
        return (value, state)
    }

    public func factorial(number: BigDecimal, state: inout State) -> BigDecimal {
        if number >= BigDecimal(3000) {
            state.isInfinity = true
            return BigDecimal.zero
        }
        if number < BigDecimal.zero {
            state.domainError = true
            return BigDecimal.zero
        }
        let doubleVal = number.doubleValue
        let intVal = number.intValue
        let decimalPart = doubleVal - Double(intVal)
        if decimalPart == 0.0 {
            let n = number.intValue
            if n < 0 {
                return BigDecimal.zero
            }
            if n <= 1 {
                return BigDecimal.one
            }
            // Exact integer factorial using BigDecimal multiplication
            var result = BigDecimal.one
            for i in 2...n {
                result = result.multiply(BigDecimal(i))
            }
            return result
        } else {
            return gammaLanczos(x: number.add(BigDecimal.one))
        }
    }

    public func gammaLanczos(x: BigDecimal) -> BigDecimal {
        let p: [Double] = [
            676.5203681218851,
            -1259.1392167224028,
            771.3234287776531,
            -176.6150291621406,
            12.507343278686905,
            -0.13857109526572012,
            9.984369578019572e-6,
            1.5056327351493116e-7
        ]
        let g = 7.0
        let z = x.doubleValue - 1.0

        var a = 0.9999999999998099
        for i in 0..<p.count {
            a += p[i] / (z + Double(i) + 1.0)
        }

        let t = z + g + 0.5
        let sqrtTwoPi = sqrt(2.0 * Double.pi)
        let firstPart = sqrtTwoPi * Foundation.pow(t, z + 0.5) * Foundation.exp(-t)
        let result = firstPart * a
        return BigDecimal(double: result, precision: 64)
    }

    public func exponentiation(x: BigDecimal, parseFactor: BigDecimal, state: inout State) -> BigDecimal {
        var value = x
        let intPart = parseFactor.intValue
        let decimalPart = parseFactor.subtract(BigDecimal(intPart))

        if value.isZero {
            state.syntaxError = false
            value = BigDecimal.zero
        } else {
            if parseFactor > BigDecimal(10000) {
                state.isInfinity = true
                value = BigDecimal.zero
            } else {
                if value < BigDecimal.zero && !decimalPart.isZero {
                    state.requireRealNumber = true
                } else if parseFactor > BigDecimal.zero {
                    let precision = max(numberPrecisionDecimal + 20, 64)
                    let intPower: BigDecimal
                    if intPart >= 0 {
                        intPower = value.pow(intPart, precision: precision, roundingMode: .halfDown)
                    } else {
                        intPower = value.pow(intPart, precision: precision, roundingMode: .halfDown)
                    }
                    if decimalPart.isZero {
                        value = intPower
                    } else {
                        let decPowerDouble = Foundation.pow(value.doubleValue, decimalPart.doubleValue)
                        if decPowerDouble.isInfinite {
                            state.isInfinity = true
                            value = BigDecimal.zero
                        } else if decPowerDouble.isNaN {
                            state.domainError = true
                            value = BigDecimal.zero
                        } else {
                            value = intPower.multiply(BigDecimal(double: decPowerDouble))
                        }
                    }

                    // Fix sqrt(2)^2 = 2 and floating-point rounding residue close to an integer
                    let valDouble = value.doubleValue
                    let dec = value.intValue
                    let fractional = valDouble - Double(dec)
                    if (fractional > 0 && fractional < 1.0e-30) || (fractional < 0 && -fractional < 1.0e-30) {
                        if abs(valDouble) < 1e15 {
                            value = BigDecimal(dec)
                        }
                    }
                } else {
                    // Negative exponent
                    let absFactor = parseFactor.unaryMinus()
                    let absIntPart = absFactor.intValue
                    let absDecimalPart = absFactor.subtract(BigDecimal(absIntPart))
                    let precision = max(numberPrecisionDecimal + 20, 64)
                    let intPower = value.pow(absIntPart, precision: precision, roundingMode: .halfDown)
                    let basePow: BigDecimal
                    if absDecimalPart.isZero {
                        basePow = intPower
                    } else {
                        let decDouble = Foundation.pow(value.doubleValue, absDecimalPart.doubleValue)
                        basePow = intPower.multiply(BigDecimal(double: decDouble))
                    }
                    if basePow.isZero {
                        state.divisionByZero = true
                        value = BigDecimal.zero
                    } else {
                        value = BigDecimal.one.divide(
                            basePow,
                            scale: max(numberPrecisionDecimal + 16, 32),
                            roundingMode: .halfDown
                        )
                    }
                }
            }
        }
        return value
    }

    public func bigDecimalSqrtFormerAndroidVersion(value: BigDecimal, precision: Int) -> BigDecimal {
        var x0 = BigDecimal.zero
        var x1 = value.divide(BigDecimal.two, scale: precision, roundingMode: .halfDown)
        var guardCount = 0
        while (x0 < x1 || x0 > x1) && guardCount < precision + 100 {
            x0 = x1
            let divided = value.divide(x0, scale: precision, roundingMode: .halfDown)
            x1 = divided.add(x0).divide(BigDecimal.two, scale: precision, roundingMode: .halfDown)
            guardCount += 1
        }
        return x1
    }

    private final class Parser {
        let chars: [Character]
        let length: Int
        let numberPrecisionDecimal: Int
        let isDegreeModeActivated: Bool
        var state: State
        let calculator: Calculator
        var pos: Int = -1
        var ch: Character = "\0"

        init(
            equation: String,
            numberPrecisionDecimal: Int,
            isDegreeModeActivated: Bool,
            initialState: State,
            calculator: Calculator
        ) {
            self.chars = Array(equation)
            self.length = self.chars.count
            self.numberPrecisionDecimal = numberPrecisionDecimal
            self.isDegreeModeActivated = isDegreeModeActivated
            self.state = initialState
            self.calculator = calculator
        }

        func parse() -> BigDecimal {
            nextChar()
            let x = parseExpression()
            if pos < length {
                state.syntaxError = true
            }
            return x
        }

        private func nextChar() {
            pos += 1
            if pos < length {
                ch = chars[pos]
            } else {
                ch = "\0"
            }
        }

        private func eat(_ target: Character) -> Bool {
            while ch == " " {
                nextChar()
            }
            if ch == target {
                nextChar()
                return true
            }
            return false
        }

        private func parseExpression() -> BigDecimal {
            var x = parseTerm()
            while true {
                if eat("+") {
                    x = x.add(parseTerm())
                } else if eat("-") {
                    x = x.subtract(parseTerm())
                } else {
                    return x
                }
            }
        }

        private func parseTerm() -> BigDecimal {
            var x = parseFactor()
            while true {
                if eat("*") {
                    x = x.multiply(parseFactor())
                } else if eat("#") {
                    let fractionDenominator = parseFactor()
                    if fractionDenominator.isZero {
                        state.divisionByZero = true
                        x = BigDecimal.zero
                    } else {
                        x = x.rem(fractionDenominator)
                    }
                } else if eat("/") {
                    let fractionDenominator = parseFactor()
                    let denomFloat = fractionDenominator.floatValue
                    let denomDouble = fractionDenominator.doubleValue
                    if fractionDenominator.isZero
                        || denomFloat == 0.0
                        || denomDouble == -2.4492935982947064e-16 {
                        state.divisionByZero = true
                        x = BigDecimal.zero
                    } else {
                        let baseScale = max(x.encodedScale - fractionDenominator.encodedScale, 0)
                        let (q, rem) = x.rawDivide(fractionDenominator, workingScale: baseScale)
                        if rem.isZero {
                            x = q
                        } else {
                            var exactQ: BigDecimal?
                            for extra in 1...20 {
                                let (q2, rem2) = x.rawDivide(fractionDenominator, workingScale: baseScale + extra)
                                if rem2.isZero {
                                    exactQ = q2
                                    break
                                }
                            }
                            if let exactQ = exactQ {
                                x = exactQ
                            } else {
                                x = x.divide(
                                    fractionDenominator,
                                    scale: numberPrecisionDecimal,
                                    roundingMode: .halfDown
                                )
                            }
                        }
                    }
                } else {
                    return x
                }
            }
        }

        private func parseFactor() -> BigDecimal {
            if eat("+") {
                return parseFactor().plus()
            }
            if eat("-") {
                return parseFactor().unaryMinus()
            }
            var x: BigDecimal
            let startPos = pos
            if eat("(") {
                x = parseExpression()
                if !eat(")") {
                    x = BigDecimal.zero
                    state.syntaxError = true
                }
            } else if (ch >= "0" && ch <= "9") || ch == "." {
                while (ch >= "0" && ch <= "9") || ch == "." {
                    nextChar()
                }
                let numStr = String(chars[startPos..<pos])
                if numStr.filter({ $0 == "." }).count > 1 {
                    x = BigDecimal.zero
                    state.syntaxError = true
                } else if numStr.count == 1 && numStr == "." {
                    x = BigDecimal.zero
                    state.syntaxError = true
                } else {
                    x = BigDecimal(numStr)
                }
            } else if eat("e") {
                x = BigDecimal(double: M_E)
            } else if eat("π") {
                x = BigDecimal(double: Double.pi)
            } else if ch >= "a" && ch <= "z" {
                while ch >= "a" && ch <= "z" {
                    nextChar()
                }
                let funcName = String(chars[startPos..<pos])
                if eat("(") {
                    x = parseExpression()
                    if !eat(")") {
                        // In upstream, missing ')' in function falls back to parseFactor()
                        x = parseFactor()
                    }
                } else {
                    x = parseFactor()
                }
                x = applyFunction(funcName, to: x)
            } else {
                x = BigDecimal.zero
                state.syntaxError = true
            }
            if eat("^") {
                x = calculator.exponentiation(x: x, parseFactor: parseFactor(), state: &state)
            }
            return x
        }

        private func applyFunction(_ funcName: String, to value: BigDecimal) -> BigDecimal {
            var x = value
            switch funcName {
            case "sqrt":
                if x >= BigDecimal.zero {
                    let integerPartLength = x.description.count
                    let maxPrecision = min(integerPartLength + 50, 1000)
                    x = x.sqrt(precision: maxPrecision)
                } else {
                    state.requireRealNumber = true
                }
            case "factorial":
                if x >= BigDecimal(3000) {
                    state.isInfinity = true
                    x = BigDecimal.zero
                } else if x < BigDecimal.zero {
                    state.domainError = true
                    x = BigDecimal.zero
                } else {
                    let intVal = x.intValue
                    let decimalPart = x.doubleValue - Double(intVal)
                    if decimalPart == 0.0 {
                        if intVal <= 1 {
                            x = BigDecimal.one
                        } else {
                            var fact = BigDecimal.one
                            for i in 2...intVal {
                                fact = fact.multiply(BigDecimal(i))
                            }
                            x = fact
                        }
                    } else {
                        let gammaInput = x.add(BigDecimal.one)
                        x = calculator.gammaLanczos(x: gammaInput)
                    }
                }
            case "ln":
                if x > BigDecimal(maxDoubleString) {
                    state.isInfinity = true
                    x = BigDecimal.zero
                } else if x <= BigDecimal.zero {
                    state.domainError = true
                    x = BigDecimal.zero
                } else {
                    x = BigDecimal(double: log(x.doubleValue))
                }
            case "logtwo":
                if x > BigDecimal(maxDoubleString) {
                    state.isInfinity = true
                    x = BigDecimal.zero
                } else if x <= BigDecimal.zero {
                    state.domainError = true
                    x = BigDecimal.zero
                } else {
                    x = BigDecimal(double: log2(x.doubleValue))
                }
            case "logten":
                if x > BigDecimal(maxDoubleString) {
                    state.isInfinity = true
                    x = BigDecimal.zero
                } else if x <= BigDecimal.zero {
                    state.domainError = true
                    x = BigDecimal.zero
                } else {
                    x = BigDecimal(double: log10(x.doubleValue))
                }
            case "xp":
                x = calculator.exponentiation(x: BigDecimal(double: M_E), parseFactor: x, state: &state)
            case "sin":
                if x > BigDecimal(maxDoubleString) {
                    state.isInfinity = true
                    x = BigDecimal.zero
                } else {
                    let angle = isDegreeModeActivated
                        ? (x.doubleValue / 180.0 * Double.pi)
                        : x.doubleValue
                    let result = Foundation.sin(angle)
                    if result > 0 && result < 1.0e-14 {
                        x = BigDecimal(0)
                    } else {
                        x = BigDecimal(double: result)
                    }
                }
            case "cos":
                if x > BigDecimal(maxDoubleString) {
                    state.isInfinity = true
                    x = BigDecimal.zero
                } else {
                    let angle = isDegreeModeActivated
                        ? (x.doubleValue / 180.0 * Double.pi)
                        : x.doubleValue
                    let result = Foundation.cos(angle)
                    if result > 0 && result < 1.0e-14 {
                        x = BigDecimal(0)
                    } else {
                        x = BigDecimal(double: result)
                    }
                }
            case "tan":
                if x > BigDecimal(maxDoubleString) {
                    state.isInfinity = true
                    x = BigDecimal.zero
                } else if javaToDegrees(x.doubleValue) == 90.0 {
                    // Tangent is undefined at (2k+1)*pi/2
                    state.domainError = true
                    x = BigDecimal.zero
                } else {
                    let angle = isDegreeModeActivated
                        ? (x.doubleValue / 180.0 * Double.pi)
                        : x.doubleValue
                    let result = Foundation.tan(angle)
                    if result > 0 && result < 1.0e-14 {
                        x = BigDecimal(0)
                    } else {
                        x = BigDecimal(double: result)
                    }
                }
            case "arcsi":
                let d = x.doubleValue
                if abs(d) > 1.0 {
                    state.domainError = true
                    x = BigDecimal.zero
                } else {
                    let result = isDegreeModeActivated
                        ? (Foundation.asin(d) * 180.0 / Double.pi)
                        : Foundation.asin(d)
                    if result > 0 && result < 1.0e-14 {
                        x = BigDecimal(0)
                    } else {
                        x = BigDecimal(double: result)
                    }
                }
            case "arcco":
                let d = x.doubleValue
                if abs(d) > 1.0 {
                    state.domainError = true
                    x = BigDecimal.zero
                } else {
                    let result = isDegreeModeActivated
                        ? (Foundation.acos(d) * 180.0 / Double.pi)
                        : Foundation.acos(d)
                    if result > 0 && result < 1.0e-14 {
                        x = BigDecimal(0)
                    } else {
                        x = BigDecimal(double: result)
                    }
                }
            case "arcta":
                if x > BigDecimal(maxDoubleString) {
                    state.isInfinity = true
                    x = BigDecimal.zero
                } else {
                    let result = isDegreeModeActivated
                        ? (Foundation.atan(x.doubleValue) * 180.0 / Double.pi)
                        : Foundation.atan(x.doubleValue)
                    if result > 0 && result < 1.0e-14 {
                        x = BigDecimal(0)
                    } else {
                        x = BigDecimal(double: result)
                    }
                }
            default:
                state.syntaxError = true
            }
            return x
        }

        private func javaToDegrees(_ x: Double) -> Double {
            x * 180.0 / Double.pi
        }

    private let maxDoubleString = "1.7976931348623157E308"
    }
}
