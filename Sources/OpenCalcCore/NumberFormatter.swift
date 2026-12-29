// SPDX-License-Identifier: GPL-3.0-only
// NumberFormatter.swift - Number grouping and formatting ported from OpenCalc

import Foundation

public enum NumberingSystem: Int, Codable, CaseIterable, Sendable {
    case international = 0
    case indian = 1

    public var description: String {
        switch self {
        case .international:
            return "International Numbering System"
        case .indian:
            return "Indian Numbering System"
        }
    }

    public static func getDescription(value: Int) -> String {
        NumberingSystem(rawValue: value)?.description ?? NumberingSystem.international.description
    }

    public static func fromValue(_ value: Int) -> NumberingSystem {
        NumberingSystem(rawValue: value) ?? .international
    }
}

public enum NumberFormatter {

    public static func format(
        text: String,
        decimalSeparatorSymbol: String = ".",
        groupingSeparatorSymbol: String = ",",
        numberingSystem: NumberingSystem = .international
    ) -> String {
        let textNoSeparator = removeSeparators(text: text, groupingSeparatorSymbol: groupingSeparatorSymbol)
        let numbersList = extractString(text: textNoSeparator, decimalSeparatorSymbol: decimalSeparatorSymbol)
        let numbersWithSeparators = addSeparators(
            numbersList: numbersList,
            decimalSeparatorSymbol: decimalSeparatorSymbol,
            groupingSeparatorSymbol: groupingSeparatorSymbol,
            numberingSystem: numberingSystem
        )
        return numbersWithSeparators.joined()
    }

    public static func extractString(text: String, decimalSeparatorSymbol: String) -> [String] {
        var result: [String] = []
        var currentNumber = ""
        let decChar = decimalSeparatorSymbol.first

        for char in text {
            if char.isNumber || (decChar != nil && (char == decChar || String(char) == decimalSeparatorSymbol)) {
                currentNumber.append(char)
            } else {
                if !currentNumber.isEmpty {
                    result.append(currentNumber)
                    currentNumber = ""
                }
                result.append(String(char))
            }
        }
        if !currentNumber.isEmpty {
            result.append(currentNumber)
        }
        return result
    }

    private static func addSeparators(
        numbersList: [String],
        decimalSeparatorSymbol: String,
        groupingSeparatorSymbol: String,
        numberingSystem: NumberingSystem
    ) -> [String] {
        return numbersList.map { item in
            if item.contains(decimalSeparatorSymbol),
               let decIndex = item.range(of: decimalSeparatorSymbol)?.lowerBound {
                if item.hasPrefix(decimalSeparatorSymbol) {
                    return item
                } else {
                    let integersPart = String(item[..<decIndex])
                    let fractionsStart = item.index(decIndex, offsetBy: decimalSeparatorSymbol.count)
                    let fractions = String(item[fractionsStart...])
                    return formatIntegers(
                        integers: integersPart,
                        groupingSeparatorSymbol: groupingSeparatorSymbol,
                        isInternational: numberingSystem == .international
                    ) + decimalSeparatorSymbol + fractions
                }
            } else {
                return formatIntegers(
                    integers: item,
                    groupingSeparatorSymbol: groupingSeparatorSymbol,
                    isInternational: numberingSystem == .international
                )
            }
        }
    }

    public static func formatIntegers(
        integers: String,
        groupingSeparatorSymbol: String,
        isInternational: Bool
    ) -> String {
        if isInternational {
            let reversed = String(integers.reversed())
            var chunks: [String] = []
            var idx = reversed.startIndex
            while idx < reversed.endIndex {
                let next = reversed.index(idx, offsetBy: 3, limitedBy: reversed.endIndex) ?? reversed.endIndex
                chunks.append(String(reversed[idx..<next]))
                idx = next
            }
            return String(chunks.joined(separator: groupingSeparatorSymbol).reversed())
        } else {
            return formatIndianNumberingSystem(numberStr: integers)
        }
    }

    private static func removeSeparators(text: String, groupingSeparatorSymbol: String) -> String {
        guard !groupingSeparatorSymbol.isEmpty else { return text }
        return text.replacingOccurrences(of: groupingSeparatorSymbol, with: "")
    }

    private static func formatIndianNumberingSystem(numberStr: String) -> String {
        let isNegative = numberStr.hasPrefix("-")
        let numberWithoutSign = isNegative ? String(numberStr.dropFirst()) : numberStr
        let numberParts = numberWithoutSign.components(separatedBy: ".")
        let integerPart = numberParts.first ?? ""
        let decimalPart = numberParts.count > 1 ? numberParts[1] : ""

        let chars = Array(integerPart)
        let length = chars.count
        var result = ""
        var count = 0

        for i in stride(from: length - 1, through: 0, by: -1) {
            result.append(chars[i])
            count += 1
            if count == 3 && i != 0 {
                result.append(",")
                count = 0
            } else if count == 2 && i != 0 && (length - i) > 3 {
                result.append(",")
                count = 0
            }
        }

        let formattedIntegerPart = String(result.reversed())
        let formattedNumber = decimalPart.isEmpty
            ? formattedIntegerPart
            : "\(formattedIntegerPart).\(decimalPart)"
        return isNegative ? "-\(formattedNumber)" : formattedNumber
    }
}
