// SPDX-License-Identifier: GPL-3.0-only
// NumberFormatterTest.swift - Unit tests ported from OpenCalc NumberFormatterTest.kt

import XCTest
@testable import OpenCalcCore

final class NumberFormatterTest: XCTestCase {

    private let decimalSeparator = "."
    private let groupingSeparator = ","

    private func format(
        _ text: String,
        _ numberingSystem: NumberingSystem = .international
    ) -> String {
        NumberFormatter.format(
            text: text,
            decimalSeparatorSymbol: decimalSeparator,
            groupingSeparatorSymbol: groupingSeparator,
            numberingSystem: numberingSystem
        )
    }

    func testGivenDecimalExpressionWhenFormattingThenFormatWithGroupingSeparator() {
        let expression = "5,000 + 5,00000"
        XCTAssertEqual(format(expression), "5,000 + 500,000")
    }

    func testGivenDecimalNumberWhenFormattingThenFormatWithGroupingSeparator() {
        XCTAssertEqual(format("12345"), "12,345")
    }

    func testGivenFloatingPointNumberWhenFormattingThenFormatWithGroupingAndDecimalSeparator() {
        XCTAssertEqual(format("1234.567"), "1,234.567")
    }

    func testGivenLargeNumberWhenFormattingThenFormatWithGroupingSeparator() {
        let number = String(Int64.max)
        XCTAssertEqual(format(number), "9,223,372,036,854,775,807")
    }

    func testGivenAlreadyFormattedNumberWhenFormattingThenKeepSameFormat() {
        XCTAssertEqual(format("123,456"), "123,456")
    }

    func testGivenNumberWithLeadingZerosWhenFormattingThenKeepLeadingZerosForDecimal() {
        XCTAssertEqual(format("00100"), "00,100")
    }

    func testGivenNumberWithLeadingZerosWhenFormattingThenKeepLeadingZerosForFloatingPoint() {
        XCTAssertEqual(format("0000.0100"), "0,000.0100")
    }

    func testGivenNegativeIntegerWhenFormattingThenFormatWithGroupingAndNegativeSign() {
        XCTAssertEqual(format("-12345"), "-12,345")
    }

    func testGivenNegativeFloatingPointWhenFormattingThenFormatWithAllSeparators() {
        XCTAssertEqual(format("-1234.567"), "-1,234.567")
    }

    func testGivenEmptyInputWhenFormattingThenReturnEmptyString() {
        XCTAssertEqual(format(""), "")
    }

    func testGivenZeroInputWhenFormattingThenReturnZero() {
        XCTAssertEqual(format("0"), "0")
    }

    func testGivenZeroWithDecimalWhenFormattingThenReturnZeroWithDecimal() {
        XCTAssertEqual(format("0.0"), "0.0")
    }

    // MARK: - Indian Numbering System Tests (from NumberFormatterTest.kt)

    func testGivenFloatingPointNumberThenFormattingInIndianNumberingSystem() {
        XCTAssertEqual(format("1234567.890", .indian), "12,34,567.890")
    }

    func testGivenLargeIntegerThenFormattingInIndianNumberingSystem() {
        XCTAssertEqual(format("987654321", .indian), "98,76,54,321")
    }

    func testGivenTwoDigitIntegerPartThenNoFormattingApplied() {
        XCTAssertEqual(format("12.34", .indian), "12.34")
    }

    func testGivenExactlyThreeDigitsThenNoCommaAdded() {
        XCTAssertEqual(format("999", .indian), "999")
    }

    func testGivenFourDigitsThenCommaIsAddedCorrectly() {
        XCTAssertEqual(format("1234", .indian), "1,234")
    }

    func testGivenFiveDigitsThenCommaIsAddedCorrectly() {
        XCTAssertEqual(format("12345", .indian), "12,345")
    }

    func testGivenSixDigitsThenCommasAreAddedCorrectly() {
        XCTAssertEqual(format("123456", .indian), "1,23,456")
    }

    func testGivenNumberWithDecimalsThenOnlyIntegerPartIsFormattedIndian() {
        XCTAssertEqual(format("9020555.555", .indian), "90,20,555.555")
    }

    func testGivenSmallNumberThenNoFormattingAppliedIndian() {
        XCTAssertEqual(format("5", .indian), "5")
    }

    func testGivenNegativeNumberThenFormattingAppliedCorrectlyIndian() {
        XCTAssertEqual(format("-1234567", .indian), "-12,34,567")
    }

    // MARK: - Additional Edge Cases

    func testCommaDecimalSeparatorEuropeanStyle() {
        let result = NumberFormatter.format(
            text: "1234,56",
            decimalSeparatorSymbol: ",",
            groupingSeparatorSymbol: " ",
            numberingSystem: .international
        )
        XCTAssertEqual(result, "1 234,56")
    }

    func testNumberingSystemDescriptionsAndFromValue() {
        XCTAssertEqual(NumberingSystem.getDescription(value: 0), "International Numbering System")
        XCTAssertEqual(NumberingSystem.getDescription(value: 1), "Indian Numbering System")
        XCTAssertEqual(NumberingSystem.getDescription(value: 99), "International Numbering System")
        XCTAssertEqual(NumberingSystem.fromValue(1), .indian)
        XCTAssertEqual(NumberingSystem.fromValue(42), .international)
    }
}
