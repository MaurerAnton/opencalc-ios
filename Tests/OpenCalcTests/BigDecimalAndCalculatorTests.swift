// SPDX-License-Identifier: GPL-3.0-only
// BigDecimalAndCalculatorTests.swift - Extended arithmetic & engine precision tests

import XCTest
@testable import OpenCalcCore

final class BigDecimalAndCalculatorTests: XCTestCase {

    func testBigDecimalBasicArithmetic() {
        let a = BigDecimal("12345678901234567890.12345")
        let b = BigDecimal("0.87655")
        let sum = a.add(b)
        XCTAssertEqual(sum.description, "12345678901234567891.00000")
        let diff = sum.subtract(b)
        XCTAssertEqual(diff.description, "12345678901234567890.12345")

        let prod = BigDecimal("12345678901234567890").multiply(BigDecimal("98765432109876543210"))
        XCTAssertEqual(prod.description, "1219326311370217952237463801111263526900")
    }

    func testBigDecimalDivisionExactAndRepeating() {
        XCTAssertEqual(BigDecimal("10").divide(BigDecimal("4")).description, "2.5")
        XCTAssertEqual(BigDecimal("1").divide(BigDecimal("8")).description, "0.125")
        XCTAssertEqual(BigDecimal("-7").divide(BigDecimal("2")).description, "-3.5")

        let third = BigDecimal("1").divide(BigDecimal("3"), scale: 10, roundingMode: .halfDown)
        XCTAssertEqual(third.description, "0.3333333333")

        let twoThird = BigDecimal("2").divide(BigDecimal("3"), scale: 10, roundingMode: .halfDown)
        XCTAssertEqual(twoThird.description, "0.6666666667")
    }

    func testBigDecimalRemainder() {
        XCTAssertEqual(BigDecimal("10").rem(BigDecimal("3")).description, "1")
        XCTAssertEqual(BigDecimal("10.5").rem(BigDecimal("3")).description, "1.5")
        XCTAssertEqual(BigDecimal("-10").rem(BigDecimal("3")).description, "-1")
    }

    func testBigDecimalRoundingModes() {
        let value = BigDecimal("2.5")
        XCTAssertEqual(value.setScale(0, roundingMode: .halfEven).description, "2")
        XCTAssertEqual(BigDecimal("3.5").setScale(0, roundingMode: .halfEven).description, "4")
        XCTAssertEqual(value.setScale(0, roundingMode: .halfUp).description, "3")
        XCTAssertEqual(value.setScale(0, roundingMode: .halfDown).description, "2")
        XCTAssertEqual(value.setScale(0, roundingMode: .up).description, "3")
        XCTAssertEqual(value.setScale(0, roundingMode: .down).description, "2")
        XCTAssertEqual(BigDecimal("-2.1").setScale(0, roundingMode: .ceiling).description, "-2")
        XCTAssertEqual(BigDecimal("2.1").setScale(0, roundingMode: .floor).description, "2")
        XCTAssertEqual(BigDecimal("-2.9").setScale(0, roundingMode: .floor).description, "-3")
    }

    func testBigDecimalScientificNotationDescription() {
        let verySmall = BigDecimal("0.0000001")
        XCTAssertEqual(verySmall.description, "1E-7")
        let huge = BigDecimal("10000000")
        XCTAssertEqual(huge.description, "10000000")
        let hugeDecimal = BigDecimal("10000000.5")
        XCTAssertEqual(hugeDecimal.description, "1.00000005E+7")
    }

    func testBigDecimalComparisonAndNegation() {
        XCTAssertLessThan(BigDecimal("1.2"), BigDecimal("1.20001"))
        XCTAssertGreaterThan(BigDecimal("2.0"), BigDecimal("1.999999"))
        XCTAssertEqual(BigDecimal("-0"), BigDecimal.zero)
        XCTAssertTrue(BigDecimal("-0").isZero)
        XCTAssertEqual(BigDecimal("5").unaryMinus().description, "-5")
        XCTAssertEqual(BigDecimal("5").abs().description, "5")
        XCTAssertEqual(BigDecimal("-5").abs().description, "5")
    }

    func testBigDecimalSqrtPrecision() {
        let two = BigDecimal(2)
        let root = two.sqrt(precision: 30)
        let squared = root.multiply(root)
        let diff = squared.subtract(two).abs()
        XCTAssertLessThan(diff, BigDecimal("1E-25"))
    }

    func testCalculatorFactorialBoundaryAndGamma() {
        let calc = Calculator(numberPrecisionDecimal: 10)
        let f0 = calc.evaluate(equation: "factorial(0)", isDegreeModeActivated: false)
        XCTAssertFalse(f0.state.hasError)
        XCTAssertEqual(f0.value.description, "1")

        let f20 = calc.evaluate(equation: "factorial(20)", isDegreeModeActivated: false)
        XCTAssertFalse(f20.state.hasError)
        XCTAssertEqual(f20.value.description, "2432902008176640000")

        let half = calc.evaluate(equation: "factorial(0.5)", isDegreeModeActivated: false)
        XCTAssertFalse(half.state.hasError)
        // Gamma(1.5) = sqrt(pi)/2 ≈ 0.886226925452758
        XCTAssertEqual(half.value.doubleValue, 0.886226925452758, accuracy: 1e-9)

        let tooBig = calc.evaluate(equation: "factorial(3000)", isDegreeModeActivated: false)
        XCTAssertTrue(tooBig.state.isInfinity)
    }

    func testCalculatorLogarithmsAndExponentiation() {
        let calc = Calculator(numberPrecisionDecimal: 10)
        let lnE = calc.evaluate(equation: "ln(xp(1))", isDegreeModeActivated: false)
        XCTAssertFalse(lnE.state.hasError)
        XCTAssertEqual(lnE.value.doubleValue, 1.0, accuracy: 1e-9)

        let log100 = calc.evaluate(equation: "logten(100)", isDegreeModeActivated: false)
        XCTAssertEqual(log100.value.doubleValue, 2.0, accuracy: 1e-9)

        let log216 = calc.evaluate(equation: "logtwo(16)", isDegreeModeActivated: false)
        XCTAssertEqual(log216.value.doubleValue, 4.0, accuracy: 1e-9)

        let negBaseFrac = calc.evaluate(equation: "(-5)^0.5", isDegreeModeActivated: false)
        XCTAssertTrue(negBaseFrac.state.requireRealNumber)

        let zeroPow = calc.evaluate(equation: "0^0", isDegreeModeActivated: false)
        XCTAssertFalse(zeroPow.state.hasError)
    }

    func testCalculatorDomainAndSyntaxErrors() {
        let calc = Calculator(numberPrecisionDecimal: 10)

        let tan90 = calc.evaluate(equation: "tan(π/2)", isDegreeModeActivated: false)
        XCTAssertTrue(tan90.state.domainError)

        let asin2 = calc.evaluate(equation: "arcsi(2)", isDegreeModeActivated: false)
        XCTAssertTrue(asin2.state.domainError)

        let acosNeg2 = calc.evaluate(equation: "arcco(-2)", isDegreeModeActivated: false)
        XCTAssertTrue(acosNeg2.state.domainError)

        let divZero = calc.evaluate(equation: "10/0", isDegreeModeActivated: false)
        XCTAssertTrue(divZero.state.divisionByZero)

        let modZero = calc.evaluate(equation: "10#0", isDegreeModeActivated: false)
        XCTAssertTrue(modZero.state.divisionByZero)

        let badSyntax = calc.evaluate(equation: "1++.", isDegreeModeActivated: false)
        XCTAssertTrue(badSyntax.state.syntaxError)
    }

    func testCalculatorStateResetAndSerialization() throws {
        var state = Calculator.State()
        state.divisionByZero = true
        state.domainError = true
        XCTAssertTrue(state.hasError)
        XCTAssertEqual(state.primaryError, .domainError)
        state.reset()
        XCTAssertFalse(state.hasError)
        XCTAssertNil(state.primaryError)

        let encoded = try JSONEncoder().encode(BigDecimal("-42.75"))
        let decoded = try JSONDecoder().decode(BigDecimal.self, from: encoded)
        XCTAssertEqual(decoded, BigDecimal("-42.75"))
    }
}
