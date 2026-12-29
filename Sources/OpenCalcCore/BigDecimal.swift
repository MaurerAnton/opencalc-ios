// SPDX-License-Identifier: GPL-3.0-only
// BigDecimal.swift - Arbitrary-precision decimal arithmetic ported from OpenCalc

import Foundation

public enum RoundingMode: String, Codable, Sendable, CaseIterable {
    case up
    case down
    case ceiling
    case floor
    case halfUp
    case halfDown
    case halfEven
    case unnecessary
}

public struct BigDecimalError: Error, Equatable, Sendable {
    public let message: String
    public init(_ message: String) {
        self.message = message
    }
}

public struct BigDecimal: Equatable, Hashable, Comparable, CustomStringConvertible, Codable, Sendable {

    public static let zero = BigDecimal(isNegative: false, digits: [0], scale: 0)
    public static let one = BigDecimal(isNegative: false, digits: [1], scale: 0)
    public static let two = BigDecimal(isNegative: false, digits: [2], scale: 0)
    public static let ten = BigDecimal(isNegative: false, digits: [1, 0], scale: 0)

    private let isNegative: Bool
    private let digits: [UInt8]
    private let scale: Int

    public var signum: Int {
        if digits == [0] { return 0 }
        return isNegative ? -1 : 1
    }

    public var isZero: Bool {
        digits == [0]
    }

    public var doubleValue: Double {
        Double(description) ?? 0.0
    }

    public var floatValue: Float {
        Float(description) ?? 0.0
    }

    public var intValue: Int {
        let truncated = truncateToInteger()
        guard !truncated.isZero else { return 0 }
        var result: Int64 = 0
        for d in truncated.digits {
            let (next, overflow) = result.multipliedReportingOverflow(by: 10)
            if overflow { return truncated.isNegative ? Int.min : Int.max }
            let (sum, addOverflow) = next.addingReportingOverflow(Int64(d))
            if addOverflow { return truncated.isNegative ? Int.min : Int.max }
            result = sum
        }
        let signed = truncated.isNegative ? -result : result
        if signed > Int64(Int.max) { return Int.max }
        if signed < Int64(Int.min) { return Int.min }
        return Int(signed)
    }

    public var ulp: BigDecimal {
        if isZero { return BigDecimal.one }
        return BigDecimal(isNegative: false, digits: [1], scale: max(scale, 0))
    }

    public var precision: Int {
        digits.count
    }

    public var unscaledValue: [UInt8] {
        digits
    }

    public var encodedScale: Int {
        scale
    }

    public init(_ value: Int) {
        self.init(String(value))
    }

    public init(_ value: Int64) {
        self.init(String(value))
    }

    public init(_ value: String) {
        self = BigDecimal.parse(value)
    }

    public init(_ value: Double) {
        self = BigDecimal.parse(Double.descriptionEqualToString(value))
    }

    public init(_ value: Double, precision: Int) {
        let base = BigDecimal.parse(Double.descriptionEqualToString(value))
        self = base.round(toPrecision: precision, roundingMode: .halfEven)
    }

    public init(double value: Double) {
        self = BigDecimal.parse(Double.descriptionEqualToString(value))
    }

    public init(double value: Double, precision: Int) {
        let base = BigDecimal.parse(Double.descriptionEqualToString(value))
        self = base.round(toPrecision: precision, roundingMode: .halfEven)
    }

    private init(isNegative: Bool, digits: [UInt8], scale: Int) {
        var d = digits
        var idx = 0
        while idx < d.count && d[idx] == 0 {
            idx += 1
        }
        if idx == d.count {
            self.isNegative = false
            self.digits = [0]
            self.scale = 0
        } else {
            let trimmed = Array(d[idx...])
            self.isNegative = isNegative
            self.digits = trimmed
            self.scale = scale
        }
    }

    private static func parse(_ raw: String) -> BigDecimal {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .zero }
        var s = trimmed
        var neg = false
        if s.hasPrefix("-") {
            neg = true
            s.removeFirst()
        } else if s.hasPrefix("+") {
            s.removeFirst()
        }

        var exponent = 0
        if let eIdx = s.firstIndex(where: { $0 == "e" || $0 == "E" }) {
            let expPart = String(s[s.index(after: eIdx)...])
            if let parsedExp = Int(expPart) {
                exponent = parsedExp
            }
            s = String(s[..<eIdx])
        }

        var integerPart = s
        var fractionalPart = ""
        if let dotIdx = s.firstIndex(of: ".") {
            integerPart = String(s[..<dotIdx])
            fractionalPart = String(s[s.index(after: dotIdx)...])
        }

        let combined = integerPart + fractionalPart
        var digitArray: [UInt8] = []
        digitArray.reserveCapacity(combined.count)
        for ch in combined {
            if let ascii = ch.asciiValue, ascii >= 48, ascii <= 57 {
                digitArray.append(ascii - 48)
            }
        }
        if digitArray.isEmpty {
            return .zero
        }
        let computedScale = fractionalPart.count - exponent
        return BigDecimal(isNegative: neg, digits: digitArray, scale: computedScale)
    }

    public func plus() -> BigDecimal {
        self
    }

    public func unaryMinus() -> BigDecimal {
        if isZero { return .zero }
        return BigDecimal(isNegative: !isNegative, digits: digits, scale: scale)
    }

    public func abs() -> BigDecimal {
        if isZero { return .zero }
        return BigDecimal(isNegative: false, digits: digits, scale: scale)
    }

    public func negate() -> BigDecimal {
        unaryMinus()
    }

    public func compare(to other: BigDecimal) -> Int {
        if isZero && other.isZero { return 0 }
        if signum != other.signum {
            return signum < other.signum ? -1 : 1
        }
        let cmp = BigDecimal.compareMagnitude(self, other)
        return isNegative ? -cmp : cmp
    }

    public static func < (lhs: BigDecimal, rhs: BigDecimal) -> Bool {
        lhs.compare(to: rhs) < 0
    }

    public static func <= (lhs: BigDecimal, rhs: BigDecimal) -> Bool {
        lhs.compare(to: rhs) <= 0
    }

    public static func > (lhs: BigDecimal, rhs: BigDecimal) -> Bool {
        lhs.compare(to: rhs) > 0
    }

    public static func >= (lhs: BigDecimal, rhs: BigDecimal) -> Bool {
        lhs.compare(to: rhs) >= 0
    }

    public static func == (lhs: BigDecimal, rhs: BigDecimal) -> Bool {
        lhs.compare(to: rhs) == 0
    }

    public func hash(into hasher: inout Hasher) {
        if isZero {
            hasher.combine(0)
            return
        }
        hasher.combine(isNegative ? -1 : 1)
        var d = digits
        var s = scale
        while d.count > 1 && d.last == 0 {
            d.removeLast()
            s -= 1
        }
        hasher.combine(d)
        hasher.combine(s)
    }

    public func add(_ other: BigDecimal) -> BigDecimal {
        if isZero { return other }
        if other.isZero { return self }
        let commonScale = max(scale, other.scale)
        let a = self.scaledDigits(toScale: commonScale)
        let b = other.scaledDigits(toScale: commonScale)

        if isNegative == other.isNegative {
            return BigDecimal(
                isNegative: isNegative,
                digits: BigDecimal.magnitudeAdd(a, b),
                scale: commonScale
            )
        } else {
            let cmp = BigDecimal.compareDigits(a, b)
            if cmp == 0 { return .zero }
            if cmp > 0 {
                return BigDecimal(
                    isNegative: isNegative,
                    digits: BigDecimal.magnitudeSubtract(a, b),
                    scale: commonScale
                )
            } else {
                return BigDecimal(
                    isNegative: other.isNegative,
                    digits: BigDecimal.magnitudeSubtract(b, a),
                    scale: commonScale
                )
            }
        }
    }

    public func subtract(_ other: BigDecimal) -> BigDecimal {
        add(other.unaryMinus())
    }

    public func multiply(_ other: BigDecimal) -> BigDecimal {
        if isZero || other.isZero { return .zero }
        var result = [UInt8](repeating: 0, count: digits.count + other.digits.count)
        for i in stride(from: digits.count - 1, through: 0, by: -1) {
            let da = Int(digits[i])
            var carry = 0
            for j in stride(from: other.digits.count - 1, through: 0, by: -1) {
                let db = Int(other.digits[j])
                let sum = Int(result[i + j + 1]) + da * db + carry
                result[i + j + 1] = UInt8(sum % 10)
                carry = sum / 10
            }
            var pos = i
            while carry > 0 {
                let sum = Int(result[pos]) + carry
                result[pos] = UInt8(sum % 10)
                carry = sum / 10
                pos -= 1
            }
        }
        return BigDecimal(
            isNegative: isNegative != other.isNegative,
            digits: result,
            scale: scale + other.scale
        )
    }

    public func divide(_ divisor: BigDecimal) -> BigDecimal {
        let baseScale = max(scale - divisor.scale, 0)
        let (q, rem) = rawDivide(divisor, workingScale: baseScale)
        if rem.isZero {
            return q
        }
        // Try progressively with +1..+20 scales for exact terminating decimals (e.g., 7/2 = 3.5)
        for extra in 1...20 {
            let (q2, rem2) = rawDivide(divisor, workingScale: baseScale + extra)
            if rem2.isZero {
                return q2
            }
        }
        return divide(divisor, scale: baseScale + 16, roundingMode: .halfDown)
    }

    public func divide(_ divisor: BigDecimal, scale targetScale: Int, roundingMode: RoundingMode) -> BigDecimal {
        guard !divisor.isZero else { return .zero }
        if isZero { return .zero }
        let (q1, remainder) = rawDivide(divisor, workingScale: targetScale + 1)
        let resultNeg = isNegative != divisor.isNegative
        if q1.isZero {
            // Drop one more digit below zero, all discarded digits are zero
            return .zero
        }
        // q1 has scale targetScale + 1 (or fewer digits if leading zeros were stripped)
        // We need to drop 1 least-significant digit from q1
        let q1Digits = q1.digits
        let firstDropped: UInt8
        let keptDigits: [UInt8]
        let lastKeptDigit: UInt8
        if q1Digits.count >= 2 {
            keptDigits = Array(q1Digits[0..<(q1Digits.count - 1)])
            firstDropped = q1Digits[q1Digits.count - 1]
            lastKeptDigit = keptDigits.last ?? 0
        } else {
            keptDigits = [0]
            firstDropped = q1Digits[0]
            lastKeptDigit = 0
        }
        let restNonZero = !remainder.isZero
        let roundUp = BigDecimal.shouldRoundUp(
            isNegative: resultNeg,
            firstDropped: firstDropped,
            restNonZero: restNonZero,
            lastKeptDigit: lastKeptDigit,
            mode: roundingMode,
            remainderNonZero: restNonZero
        )
        if roundUp {
            let incremented = BigDecimal.magnitudeAdd(keptDigits, [1])
            return BigDecimal(isNegative: resultNeg, digits: incremented, scale: targetScale)
        }
        return BigDecimal(isNegative: resultNeg, digits: keptDigits, scale: targetScale)
    }

    public func rem(_ divisor: BigDecimal) -> BigDecimal {
        if divisor.isZero {
            return .zero
        }
        let quotientInt = self.divide(divisor, scale: 0, roundingMode: .down)
        return self.subtract(quotientInt.multiply(divisor))
    }

    public func setScale(_ newScale: Int, roundingMode: RoundingMode) -> BigDecimal {
        withScale(newScale, roundingMode: roundingMode)
    }

    public func withScale(_ newScale: Int, roundingMode: RoundingMode) -> BigDecimal {
        if newScale == scale { return self }
        if newScale > scale {
            let diff = newScale - scale
            let padded = digits + [UInt8](repeating: 0, count: diff)
            return BigDecimal(isNegative: isNegative, digits: padded, scale: newScale)
        }
        // newScale < scale: truncate digits and round
        let dropCount = scale - newScale
        if dropCount >= digits.count {
            // Value magnitude is less than 10^(-newScale)
            let firstDropped = digits[0]
            let remainderNonZero = !isZero
            let extraCheckAllZero = digits.dropFirst().allSatisfy { $0 == 0 }
            _ = extraCheckAllZero
            // Rounding decision based on value relative to 0.5 * 10^(-newScale)
            // When dropCount > digits.count, first dropped digit is 0 and value < 0.5 ulp
            // When dropCount == digits.count, first digit is digits[0], remaining are digits[1...]
            var roundUp = false
            if dropCount == digits.count {
                let first = digits[0]
                let restNonZero = digits.dropFirst().contains { $0 != 0 }
                roundUp = BigDecimal.shouldRoundUp(
                    isNegative: isNegative,
                    firstDropped: first,
                    restNonZero: restNonZero,
                    lastKeptDigit: 0,
                    mode: roundingMode,
                    remainderNonZero: remainderNonZero
                )
            } else {
                roundUp = false
            }
            _ = firstDropped
            if roundUp {
                return BigDecimal(isNegative: isNegative, digits: [1], scale: newScale)
            }
            return .zero
        }

        let keepCount = digits.count - dropCount
        let kept = Array(digits[0..<keepCount])
        let firstDropped = digits[keepCount]
        let restNonZero = digits[(keepCount + 1)...].contains { $0 != 0 }
        let lastKept = kept.last ?? 0
        let roundUp = BigDecimal.shouldRoundUp(
            isNegative: isNegative,
            firstDropped: firstDropped,
            restNonZero: restNonZero,
            lastKeptDigit: lastKept,
            mode: roundingMode,
            remainderNonZero: true
        )
        if roundUp {
            let incremented = BigDecimal.magnitudeAdd(kept, [1])
            return BigDecimal(isNegative: isNegative, digits: incremented, scale: newScale)
        }
        return BigDecimal(isNegative: isNegative, digits: kept, scale: newScale)
    }

    public func round(toPrecision targetPrecision: Int, roundingMode: RoundingMode) -> BigDecimal {
        if isZero || targetPrecision <= 0 { return .zero }
        if targetPrecision >= digits.count { return self }
        let newScale = scale - (digits.count - targetPrecision)
        return withScale(newScale, roundingMode: roundingMode)
    }

    public func pow(_ exponent: Int) -> BigDecimal {
        if exponent == 0 { return .one }
        if exponent < 0 {
            let positive = pow(-exponent)
            return BigDecimal.one.divide(positive, scale: 16, roundingMode: .halfDown)
        }
        var result = BigDecimal.one
        var base = self
        var exp = exponent
        while exp > 0 {
            if (exp & 1) == 1 {
                result = result.multiply(base)
            }
            exp >>= 1
            if exp > 0 {
                base = base.multiply(base)
            }
        }
        return result
    }

    public func pow(_ exponent: Int, precision: Int, roundingMode: RoundingMode = .halfDown) -> BigDecimal {
        if exponent == 0 { return .one }
        if exponent < 0 {
            let positive = pow(-exponent)
            return BigDecimal.one.divide(positive, scale: precision, roundingMode: roundingMode)
        }
        return pow(exponent).round(toPrecision: precision, roundingMode: roundingMode)
    }

    public func sqrt(precision: Int) -> BigDecimal {
        if isZero { return .zero }
        let ctx = max(precision, 1)
        var x0 = BigDecimal.zero
        var x1 = self.divide(BigDecimal.two, scale: ctx, roundingMode: .halfDown)
        var iterations = 0
        while (x0 < x1 || x0 > x1) && iterations < ctx + 100 {
            x0 = x1
            let quotient = self.divide(x0, scale: ctx, roundingMode: .halfDown)
            x1 = quotient.add(x0).divide(BigDecimal.two, scale: ctx, roundingMode: .halfDown)
            iterations += 1
        }
        return x1
    }

    public var description: String {
        if isZero {
            return "0"
        }
        let precisionCount = digits.count
        let adjusted = precisionCount - scale - 1
        let signPrefix = isNegative ? "-" : ""

        if scale >= 0 && adjusted >= -6 {
            if scale == 0 {
                return signPrefix + digits.map { String($0) }.joined()
            }
            if precisionCount <= scale {
                let zeros = String(repeating: "0", count: scale - precisionCount)
                let body = digits.map { String($0) }.joined()
                return signPrefix + "0." + zeros + body
            } else {
                let splitIndex = precisionCount - scale
                let intPart = digits[0..<splitIndex].map { String($0) }.joined()
                let fracPart = digits[splitIndex...].map { String($0) }.joined()
                return signPrefix + intPart + "." + fracPart
            }
        }

        // Scientific notation matching Java BigDecimal.toString()
        let firstDigit = String(digits[0])
        let rest = digits.dropFirst().map { String($0) }.joined()
        let mantissa = rest.isEmpty ? firstDigit : "\(firstDigit).\(rest)"
        let expSign = adjusted >= 0 ? "+" : ""
        return "\(signPrefix)\(mantissa)E\(expSign)\(adjusted)"
    }

    public var plainStringWithoutTrailingZeros: String {
        if isZero { return "0" }
        var intDigits = [UInt8]()
        var fracDigits = [UInt8]()

        if scale >= 0 {
            if digits.count <= scale {
                intDigits = [0]
                fracDigits = [UInt8](repeating: 0, count: scale - digits.count) + digits
            } else {
                let splitIndex = digits.count - scale
                intDigits = Array(digits[0..<splitIndex])
                fracDigits = Array(digits[splitIndex...])
            }
        } else {
            let zeros = [UInt8](repeating: 0, count: -scale)
            intDigits = digits + zeros
            fracDigits = []
        }

        while fracDigits.last == 0 {
            fracDigits.removeLast()
        }
        let intStr = intDigits.map { String($0) }.joined()
        let fracStr = fracDigits.isEmpty ? "" : "." + fracDigits.map { String($0) }.joined()
        let prefix = isNegative ? "-" : ""
        return prefix + intStr + fracStr
    }

    private func scaledDigits(toScale targetScale: Int) -> [UInt8] {
        if targetScale == scale { return digits }
        if targetScale > scale {
            return digits + [UInt8](repeating: 0, count: targetScale - scale)
        }
        // targetScale < scale: drop trailing digits (used only on alignment, targetScale is max so won't happen)
        let drop = scale - targetScale
        if drop >= digits.count { return [0] }
        return Array(digits[0..<(digits.count - drop)])
    }

    private func truncateToInteger() -> BigDecimal {
        if scale <= 0 { return self }
        if scale >= digits.count { return .zero }
        let keep = digits.count - scale
        return BigDecimal(isNegative: isNegative, digits: Array(digits[0..<keep]), scale: 0)
    }

    func rawDivide(
        _ divisor: BigDecimal,
        workingScale: Int
    ) -> (BigDecimal, BigDecimal) {
        guard !divisor.isZero else {
            return (.zero, .zero)
        }
        if isZero {
            return (.zero, .zero)
        }

        let resultNeg = isNegative != divisor.isNegative
        let shift = workingScale + divisor.scale - scale
        var num = digits
        var den = divisor.digits
        if shift > 0 {
            num.append(contentsOf: [UInt8](repeating: 0, count: shift))
        } else if shift < 0 {
            den.append(contentsOf: [UInt8](repeating: 0, count: -shift))
        }

        var quotientDigits = [UInt8](repeating: 0, count: num.count)
        var remainder = [UInt8]()

        for i in 0..<num.count {
            if remainder.isEmpty && num[i] == 0 {
                quotientDigits[i] = 0
                continue
            }
            remainder.append(num[i])
            while remainder.count > 1 && remainder[0] == 0 {
                remainder.removeFirst()
            }
            var qDigit: UInt8 = 0
            if BigDecimal.compareDigits(remainder, den) >= 0 {
                for d in stride(from: 9, through: 1, by: -1) {
                    let product = BigDecimal.magnitudeMultiplySingle(den, by: UInt8(d))
                    if BigDecimal.compareDigits(remainder, product) >= 0 {
                        remainder = BigDecimal.magnitudeSubtract(remainder, product)
                        qDigit = UInt8(d)
                        break
                    }
                }
            }
            quotientDigits[i] = qDigit
        }

        let qBase = BigDecimal(isNegative: resultNeg, digits: quotientDigits, scale: workingScale)
        let hasRem = !remainder.isEmpty && remainder != [0]
        return (qBase, hasRem ? .one : .zero)
    }

    private static func magnitudeMultiplySingle(_ digits: [UInt8], by scalar: UInt8) -> [UInt8] {
        var result = [UInt8](repeating: 0, count: digits.count + 1)
        var carry = 0
        let s = Int(scalar)
        for i in stride(from: digits.count - 1, through: 0, by: -1) {
            let v = Int(digits[i]) * s + carry
            result[i + 1] = UInt8(v % 10)
            carry = v / 10
        }
        result[0] = UInt8(carry)
        return result
    }

    private static func compareMagnitude(_ a: BigDecimal, _ b: BigDecimal) -> Int {
        if a.isZero && b.isZero { return 0 }
        if a.isZero { return -1 }
        if b.isZero { return 1 }
        let commonScale = max(a.scale, b.scale)
        let da = a.scaledDigits(toScale: commonScale)
        let db = b.scaledDigits(toScale: commonScale)
        return compareDigits(da, db)
    }

    private static func compareDigits(_ a: [UInt8], _ b: [UInt8]) -> Int {
        var ia = 0
        while ia < a.count && a[ia] == 0 { ia += 1 }
        var ib = 0
        while ib < b.count && b[ib] == 0 { ib += 1 }
        let lenA = a.count - ia
        let lenB = b.count - ib
        if lenA != lenB { return lenA < lenB ? -1 : 1 }
        for k in 0..<lenA {
            if a[ia + k] != b[ib + k] {
                return a[ia + k] < b[ib + k] ? -1 : 1
            }
        }
        return 0
    }

    private static func magnitudeAdd(_ a: [UInt8], _ b: [UInt8]) -> [UInt8] {
        let maxLen = max(a.count, b.count)
        var result = [UInt8](repeating: 0, count: maxLen + 1)
        var carry = 0
        var ia = a.count - 1
        var ib = b.count - 1
        var ir = maxLen
        while ir > 0 {
            let va = ia >= 0 ? Int(a[ia]) : 0
            let vb = ib >= 0 ? Int(b[ib]) : 0
            let sum = va + vb + carry
            result[ir] = UInt8(sum % 10)
            carry = sum / 10
            ia -= 1
            ib -= 1
            ir -= 1
        }
        result[0] = UInt8(carry)
        return result
    }

    private static func magnitudeSubtract(_ a: [UInt8], _ b: [UInt8]) -> [UInt8] {
        // Assumes |a| >= |b|
        let maxLen = max(a.count, b.count)
        var result = [UInt8](repeating: 0, count: maxLen)
        var borrow = 0
        var ia = a.count - 1
        var ib = b.count - 1
        var ir = maxLen - 1
        while ir >= 0 {
            let va = ia >= 0 ? Int(a[ia]) : 0
            let vb = ib >= 0 ? Int(b[ib]) : 0
            var diff = va - vb - borrow
            if diff < 0 {
                diff += 10
                borrow = 1
            } else {
                borrow = 0
            }
            result[ir] = UInt8(diff)
            ia -= 1
            ib -= 1
            ir -= 1
        }
        return result
    }

    private static func shouldRoundUp(
        isNegative: Bool,
        firstDropped: UInt8,
        restNonZero: Bool,
        lastKeptDigit: UInt8,
        mode: RoundingMode,
        remainderNonZero: Bool
    ) -> Bool {
        let discardedAllZero = (firstDropped == 0 && !restNonZero)
        switch mode {
        case .unnecessary:
            return false
        case .down:
            return false
        case .up:
            return !discardedAllZero
        case .ceiling:
            if isNegative { return false }
            return !discardedAllZero
        case .floor:
            if isNegative { return !discardedAllZero }
            return false
        case .halfUp, .halfDown, .halfEven:
            if firstDropped > 5 { return true }
            if firstDropped < 5 { return false }
            if restNonZero {
                return true
            }
            if mode == .halfUp { return true }
            if mode == .halfDown { return false }
            // halfEven
            return (lastKeptDigit % 2) == 1
        }
    }
}

private extension Double {
    static func descriptionEqualToString(_ value: Double) -> String {
        if value.isNaN { return "NaN" }
        if value.isInfinite { return value > 0 ? "Infinity" : "-Infinity" }
        if value == 0 { return "0" }
        return String(value)
    }
}
