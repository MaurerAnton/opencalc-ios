// SPDX-License-Identifier: GPL-3.0-only
// ExpressionUnitTest.swift - Unit tests ported from OpenCalc ExpressionUnitTest.kt

import XCTest
@testable import OpenCalcCore

final class ExpressionUnitTest: XCTestCase {

    private let decimalSeparatorSymbol = "."
    private let groupingSeparatorSymbol = ","
    private let expression = Expression()
    private let calculator = Calculator(numberPrecisionDecimal: 10)

    private func calculate(_ input: String, _ isDegreeModeActivated: Bool) -> Double {
        let cleaned = expression.getCleanExpression(
            calculation: input,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol
        )
        return calculator.evaluate(equation: cleaned, isDegreeModeActivated: isDegreeModeActivated).value.doubleValue
    }

    func testPercentageIsCorrect() {
        XCTAssertEqual(calculate("100*95%", false), 95.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(10*10)*95%", false), 95.0, accuracy: 0.0)
        XCTAssertEqual(calculate("100*100%", false), 100.0, accuracy: 0.0)
        XCTAssertEqual(calculate("100*100/100*100%", false), 100.0, accuracy: 0.0)
        XCTAssertEqual(calculate("100%10", false), 10.0, accuracy: 0.0)
        XCTAssertEqual(calculate("10%10%", false), 0.01, accuracy: 0.0)
        XCTAssertEqual(calculate("900/10%", false), 9000.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(5+4)%", false), 0.09, accuracy: 0.0)
        XCTAssertEqual(calculate("5+4%", false), 5.2, accuracy: 0.0)
        XCTAssertEqual(calculate("(5+4)%", false), 0.09, accuracy: 0.0)
        XCTAssertEqual(calculate("(50+2)+3%", false), 53.56, accuracy: 0.0)
        XCTAssertEqual(calculate("52+(1+2)%", false), 53.56, accuracy: 0.0)
        XCTAssertEqual(calculate("(50+2)+(1+2)%", false), 53.56, accuracy: 0.0)
        XCTAssertEqual(calculate("164+(265-20%)", true), 376.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(265-20%)+164", true), 376.0, accuracy: 0.0)
        XCTAssertEqual(calculate("164+(265-20%)%", true), 511.68, accuracy: 0.0)
        XCTAssertEqual(calculate("(164+(265-20%)%)+345%", true), 2276.976, accuracy: 0.0)
        XCTAssertEqual(calculate("164%+(265-20%)%+345%", true), 18.75176, accuracy: 0.0)
    }

    func testAdditionIsCorrect() {
        XCTAssertEqual(calculate("1+1", false), 2.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(1+1)+1", false), 3.0, accuracy: 0.0)
    }

    func testNestedFactorialIsCorrect() {
        XCTAssertEqual(calculate("(3!)!", false), 720.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(2!)!", false), 2.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(1!)!", false), 1.0, accuracy: 0.0)
    }

    func testNumberFactorialEqualsDecimalFactorial() {
        let number1 = calculate("59!", false)
        let decimalNumber1 = calculate("59.0!", false)
        XCTAssertEqual(number1, decimalNumber1, accuracy: 0.0)

        let number2 = calculate("100!", false)
        let decimalNumber2 = calculate("100.0!", false)
        XCTAssertEqual(number2, decimalNumber2, accuracy: 0.0)

        let number3 = calculate("3004!", false)
        let decimalNumber3 = calculate("3004.0!", false)
        XCTAssertEqual(number3, decimalNumber3, accuracy: 0.0)
    }

    func testDecimalFactorialShowsCorrectResult() {
        let factorial1 = calculate("5.003!", false)
        XCTAssertEqual(factorial1, 120.6158752971739, accuracy: 1e-10)

        let factorial2 = calculate("3.01!", false)
        XCTAssertEqual(factorial2, 6.075928540616668, accuracy: 1e-10)

        let factorial3 = calculate("7.08!", false)
        XCTAssertEqual(factorial3, 5924.414931297129, accuracy: 1e-8)
    }

    func testPowIsCorrect() {
        XCTAssertEqual(calculate("4^3", false), 64.0, accuracy: 0.0)
        XCTAssertEqual(calculate("5^-5", false), 0.00032, accuracy: 0.0)
        XCTAssertEqual(calculate("2^3.5", false), 11.31370849898476, accuracy: 0.0000001)
        XCTAssertEqual(calculate("2^-3.5", false), 0.08838834764, accuracy: 0.0000001)
        XCTAssertEqual(calculate("0^2", false), 0.0, accuracy: 0.0)
        XCTAssertEqual(calculate("2^(2+1)", true), 8.0, accuracy: 0.0)
    }

    func testSubtractionIsCorrect() {
        XCTAssertEqual(calculate("1-1", false), 0.0, accuracy: 0.0)
        XCTAssertEqual(calculate("1-1-1", false), -1.0, accuracy: 0.0)
    }

    func testDivisionIsCorrect() {
        XCTAssertEqual(calculate("0.5/0.01", false), 50.0, accuracy: 0.0)
        XCTAssertEqual(calculate("7/2", false), 3.5, accuracy: 0.0)
    }

    func testFactorialIsCorrect() {
        XCTAssertEqual(calculate("0!", false), 1.0, accuracy: 0.0)
        XCTAssertEqual(calculate("5!", false), 120.0, accuracy: 0.0)
        XCTAssertEqual(calculate("10!", false), 3628800.0, accuracy: 0.0)
        XCTAssertEqual(calculate("5!+5!", false), 240.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(3!)!+(3!)!", false), 1440.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(3!)!/(3!)!", false), 1.0, accuracy: 0.0)
    }

    func testFactorialPercentIsCorrect() {
        XCTAssertEqual(calculate("5!%", false), 1.2, accuracy: 0.0)
        XCTAssertEqual(calculate("(5!%)+(5!%)", false), 2.4, accuracy: 0.0)
        XCTAssertEqual(calculate("5!%+5!%", false), 2.64, accuracy: 0.0)
    }

    func testSqrtIsCorrect() {
        XCTAssertEqual(calculate("√2^2", false), 2.0, accuracy: 0.0)
        XCTAssertEqual(calculate("√9", false), 3.0, accuracy: 0.0)
        XCTAssertEqual(calculate("√0.00", false), 0.0, accuracy: 0.0)
        XCTAssertEqual(calculate("√0.0", false), 0.0, accuracy: 0.0)
    }

    func testTrigonometricFunctionsIsCorrect() {
        // In radians
        XCTAssertEqual(calculate("cos(0)", false), 1.0, accuracy: 0.0)
        XCTAssertEqual(calculate("1*cos(0)", false), 1.0, accuracy: 0.0)
        XCTAssertEqual(calculate("1+cos(0)", false), 2.0, accuracy: 0.0)
        XCTAssertEqual(calculate("1-cos(0)", false), 0.0, accuracy: 0.0)
        XCTAssertEqual(calculate("2^cos(0)", false), 2.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(cos(0))", false), 1.0, accuracy: 0.0)
        XCTAssertEqual(calculate("cos(2)", false), -0.4161468365471424, accuracy: 0.0)
        XCTAssertEqual(calculate("tan(π/2)", false), 0.0, accuracy: 0.0)
        XCTAssertEqual(calculate("tan(45)", true), 0.9999999999999999, accuracy: 1e-14)
        XCTAssertEqual(calculate("sin(220)", true), -0.6427876096865393, accuracy: 0.0)
        XCTAssertEqual(calculate("sin(5!)", true), 0.8660254037844387, accuracy: 0.0)
        XCTAssertEqual(calculate("sin(1+1)", true), 0.03489949670250097, accuracy: 0.0)
        XCTAssertEqual(calculate("1^(1/sin(2π))", true), 1.0, accuracy: 0.0)
        XCTAssertEqual(calculate("1^(1/sin(2π))", false), 1.0, accuracy: 0.0)
    }

    func testLog2IsCorrect() {
        XCTAssertEqual(calculate("log₂(8)", false), 3.0, accuracy: 0.0)
        XCTAssertEqual(calculate("log₂(5)+5*log(5)", false), 5.816778116567456, accuracy: 1e-12)
    }

    func testFactorialSquareIsCorrect() {
        XCTAssertEqual(calculate("(√16)!", false), 24.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(√16)!+(√16)!", false), 48.0, accuracy: 0.0)
        XCTAssertEqual(calculate("(√16)!+(√16)!+(√16)!", false), 72.0, accuracy: 0.0)
    }

    // MARK: - Additional Expression Edge Cases

    func testInverseTrigAndExponentialFunctions() {
        XCTAssertEqual(calculate("sin⁻¹(1)", true), 90.0, accuracy: 1e-9)
        XCTAssertEqual(calculate("cos⁻¹(1)", true), 0.0, accuracy: 1e-9)
        XCTAssertEqual(calculate("tan⁻¹(1)", true), 45.0, accuracy: 1e-9)
        XCTAssertEqual(calculate("exp(1)", false), 2.718281828459045, accuracy: 1e-9)
        XCTAssertEqual(calculate("cos⁻¹(0)", true), 90.0, accuracy: 1e-9)
    }

    func testImplicitMultiplicationAndScientificNotation() {
        XCTAssertEqual(calculate("2(3+4)", false), 14.0, accuracy: 0.0)
        XCTAssertEqual(calculate("2π", false), 2.0 * Double.pi, accuracy: 1e-9)
        XCTAssertEqual(calculate("(1+2)(3+4)", false), 21.0, accuracy: 0.0)
        XCTAssertEqual(calculate("2E3", false), 2000.0, accuracy: 1e-9)
        XCTAssertEqual(calculate("2^10", false), 1024.0, accuracy: 0.0)
    }

    func testModuloOperator() {
        XCTAssertEqual(calculate("10#3", false), 1.0, accuracy: 0.0)
        XCTAssertEqual(calculate("20#6", false), 2.0, accuracy: 0.0)
        XCTAssertEqual(calculate("7.5#2", false), 1.5, accuracy: 0.0)
    }

    func testErrorConditions() {
        let divResult = calculator.evaluate(equation: "5/0", isDegreeModeActivated: false)
        XCTAssertTrue(divResult.state.divisionByZero)

        let sqrtNeg = calculator.evaluate(equation: "sqrt(-4)", isDegreeModeActivated: false)
        XCTAssertTrue(sqrtNeg.state.requireRealNumber)

        let logZero = calculator.evaluate(equation: "logten(0)", isDegreeModeActivated: false)
        XCTAssertTrue(logZero.state.domainError)

        let factNeg = calculator.evaluate(equation: "factorial(-1)", isDegreeModeActivated: false)
        XCTAssertTrue(factNeg.state.domainError)

        let factHuge = calculator.evaluate(equation: "factorial(3500)", isDegreeModeActivated: false)
        XCTAssertTrue(factHuge.state.isInfinity)

        let unknownFn = calculator.evaluate(equation: "foobar(2)", isDegreeModeActivated: false)
        XCTAssertTrue(unknownFn.state.syntaxError)

        let missingParen = expression.getCleanExpression(calculation: "(1+2")
        XCTAssertEqual(missingParen, "(1+2)")
    }
}
