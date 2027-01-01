// SPDX-License-Identifier: GPL-3.0-only
// BigDecimal.ts - Arbitrary-precision decimal arithmetic ported from OpenCalcCore/BigDecimal.swift

export type RoundingMode =
  | 'up'
  | 'down'
  | 'ceiling'
  | 'floor'
  | 'halfUp'
  | 'halfDown'
  | 'halfEven'
  | 'unnecessary';

export class BigDecimalError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'BigDecimalError';
  }
}

export class BigDecimal {
  static readonly zero = new BigDecimal(false, [0], 0);
  static readonly one = new BigDecimal(false, [1], 0);
  static readonly two = new BigDecimal(false, [2], 0);
  static readonly ten = new BigDecimal(false, [1, 0], 0);

  private readonly isNegative: boolean;
  private readonly digits: number[];
  private readonly scale: number;

  private constructor(isNegative: boolean, digits: number[], scale: number) {
    let idx = 0;
    while (idx < digits.length && digits[idx] === 0) idx++;
    if (idx === digits.length) {
      this.isNegative = false;
      this.digits = [0];
      this.scale = 0;
    } else {
      this.isNegative = isNegative;
      this.digits = digits.slice(idx);
      this.scale = scale;
    }
  }

  static from(value: string | number | bigint | BigDecimal): BigDecimal {
    if (value instanceof BigDecimal) return value;
    if (typeof value === 'bigint') return BigDecimal.parse(value.toString());
    if (typeof value === 'number') return BigDecimal.fromDouble(value);
    return BigDecimal.parse(value);
  }

  static fromDouble(value: number, precision?: number): BigDecimal {
    if (Number.isNaN(value)) return BigDecimal.parse('NaN');
    if (!Number.isFinite(value)) return BigDecimal.parse(value > 0 ? 'Infinity' : '-Infinity');
    if (value === 0) return BigDecimal.zero;
    // Expand exponential notation from JS String(value)
    const s = value.toString();
    const base = BigDecimal.parse(s);
    if (precision !== undefined) {
      return base.round(precision, 'halfEven');
    }
    return base;
  }

  static parse(raw: string): BigDecimal {
    const trimmed = raw.trim();
    if (!trimmed) return BigDecimal.zero;
    let s = trimmed;
    let neg = false;
    if (s.startsWith('-')) {
      neg = true;
      s = s.slice(1);
    } else if (s.startsWith('+')) {
      s = s.slice(1);
    }
    let exponent = 0;
    const eIdx = s.search(/[eE]/);
    if (eIdx >= 0) {
      const expPart = s.slice(eIdx + 1);
      if (/^[+-]?\d+$/.test(expPart)) {
        exponent = parseInt(expPart, 10);
      }
      s = s.slice(0, eIdx);
    }
    let integerPart = s;
    let fractionalPart = '';
    const dotIdx = s.indexOf('.');
    if (dotIdx >= 0) {
      integerPart = s.slice(0, dotIdx);
      fractionalPart = s.slice(dotIdx + 1);
    }
    const combined = integerPart + fractionalPart;
    const digitArray: number[] = [];
    for (let i = 0; i < combined.length; i++) {
      const code = combined.charCodeAt(i);
      if (code >= 48 && code <= 57) {
        digitArray.push(code - 48);
      }
    }
    if (digitArray.length === 0) return BigDecimal.zero;
    const computedScale = fractionalPart.length - exponent;
    return new BigDecimal(neg, digitArray, computedScale);
  }

  get signum(): number {
    if (this.isZero) return 0;
    return this.isNegative ? -1 : 1;
  }

  get isZero(): boolean {
    return this.digits.length === 1 && this.digits[0] === 0;
  }

  get doubleValue(): number {
    return parseFloat(this.toString()) || 0.0;
  }

  get intValue(): number {
    const truncated = this.truncateToInteger();
    if (truncated.isZero) return 0;
    let result = 0n;
    for (const d of truncated.digits) {
      result = result * 10n + BigInt(d);
    }
    const signed = truncated.isNegative ? -result : result;
    const maxSafe = BigInt(Number.MAX_SAFE_INTEGER);
    if (signed > maxSafe) return Number.MAX_SAFE_INTEGER;
    if (signed < -maxSafe) return Number.MIN_SAFE_INTEGER;
    return Number(signed);
  }

  get precision(): number {
    return this.digits.length;
  }

  get unscaledValue(): number[] {
    return this.digits.slice();
  }

  get encodedScale(): number {
    return this.scale;
  }

  plus(): BigDecimal {
    return this;
  }

  unaryMinus(): BigDecimal {
    if (this.isZero) return BigDecimal.zero;
    return new BigDecimal(!this.isNegative, this.digits, this.scale);
  }

  abs(): BigDecimal {
    if (this.isZero) return BigDecimal.zero;
    return new BigDecimal(false, this.digits, this.scale);
  }

  compareTo(other: BigDecimal): number {
    if (this.isZero && other.isZero) return 0;
    if (this.signum !== other.signum) return this.signum < other.signum ? -1 : 1;
    const cmp = BigDecimal.compareMagnitude(this, other);
    return this.isNegative ? -cmp : cmp;
  }

  add(other: BigDecimal): BigDecimal {
    if (this.isZero) return other;
    if (other.isZero) return this;
    const commonScale = Math.max(this.scale, other.scale);
    const a = this.scaledDigits(commonScale);
    const b = other.scaledDigits(commonScale);
    if (this.isNegative === other.isNegative) {
      return new BigDecimal(this.isNegative, BigDecimal.magnitudeAdd(a, b), commonScale);
    }
    const cmp = BigDecimal.compareDigits(a, b);
    if (cmp === 0) return BigDecimal.zero;
    if (cmp > 0) {
      return new BigDecimal(this.isNegative, BigDecimal.magnitudeSubtract(a, b), commonScale);
    }
    return new BigDecimal(other.isNegative, BigDecimal.magnitudeSubtract(b, a), commonScale);
  }

  subtract(other: BigDecimal): BigDecimal {
    return this.add(other.unaryMinus());
  }

  multiply(other: BigDecimal): BigDecimal {
    if (this.isZero || other.isZero) return BigDecimal.zero;
    const result = new Array<number>(this.digits.length + other.digits.length).fill(0);
    for (let i = this.digits.length - 1; i >= 0; i--) {
      const da = this.digits[i];
      let carry = 0;
      for (let j = other.digits.length - 1; j >= 0; j--) {
        const db = other.digits[j];
        const sum = result[i + j + 1] + da * db + carry;
        result[i + j + 1] = sum % 10;
        carry = Math.floor(sum / 10);
      }
      let pos = i;
      while (carry > 0) {
        const sum = result[pos] + carry;
        result[pos] = sum % 10;
        carry = Math.floor(sum / 10);
        pos--;
      }
    }
    return new BigDecimal(this.isNegative !== other.isNegative, result, this.scale + other.scale);
  }

  divide(divisor: BigDecimal, targetScale?: number, roundingMode: RoundingMode = 'halfDown'): BigDecimal {
    if (targetScale !== undefined) {
      if (divisor.isZero || this.isZero) return BigDecimal.zero;
      const [q1, rem] = this.rawDivide(divisor, targetScale + 1);
      const resultNeg = this.isNegative !== divisor.isNegative;
      if (q1.isZero) return BigDecimal.zero;
      const q1Digits = q1.digits;
      let firstDropped: number;
      let keptDigits: number[];
      let lastKeptDigit: number;
      if (q1Digits.length >= 2) {
        keptDigits = q1Digits.slice(0, q1Digits.length - 1);
        firstDropped = q1Digits[q1Digits.length - 1];
        lastKeptDigit = keptDigits[keptDigits.length - 1] ?? 0;
      } else {
        keptDigits = [0];
        firstDropped = q1Digits[0];
        lastKeptDigit = 0;
      }
      const restNonZero = !rem.isZero;
      const roundUp = BigDecimal.shouldRoundUp(
        resultNeg,
        firstDropped,
        restNonZero,
        lastKeptDigit,
        roundingMode,
        restNonZero,
      );
      if (roundUp) {
        const inc = BigDecimal.magnitudeAdd(keptDigits, [1]);
        return new BigDecimal(resultNeg, inc, targetScale);
      }
      return new BigDecimal(resultNeg, keptDigits, targetScale);
    }

    if (divisor.isZero) return BigDecimal.zero;
    const baseScale = Math.max(this.scale - divisor.scale, 0);
    const [q, rem] = this.rawDivide(divisor, baseScale);
    if (rem.isZero) return q;
    for (let extra = 1; extra <= 20; extra++) {
      const [q2, rem2] = this.rawDivide(divisor, baseScale + extra);
      if (rem2.isZero) return q2;
    }
    return this.divide(divisor, baseScale + 16, 'halfDown');
  }

  rem(divisor: BigDecimal): BigDecimal {
    if (divisor.isZero) return BigDecimal.zero;
    const quotientInt = this.divide(divisor, 0, 'down');
    return this.subtract(quotientInt.multiply(divisor));
  }

  withScale(newScale: number, roundingMode: RoundingMode): BigDecimal {
    if (newScale === this.scale) return this;
    if (newScale > this.scale) {
      const diff = newScale - this.scale;
      const padded = this.digits.concat(new Array<number>(diff).fill(0));
      return new BigDecimal(this.isNegative, padded, newScale);
    }
    const dropCount = this.scale - newScale;
    if (dropCount >= this.digits.length) {
      const remainderNonZero = !this.isZero;
      let roundUp = false;
      if (dropCount === this.digits.length) {
        const first = this.digits[0];
        const restNonZero = this.digits.slice(1).some((d) => d !== 0);
        roundUp = BigDecimal.shouldRoundUp(
          this.isNegative,
          first,
          restNonZero,
          0,
          roundingMode,
          remainderNonZero,
        );
      }
      if (roundUp) return new BigDecimal(this.isNegative, [1], newScale);
      return BigDecimal.zero;
    }
    const keepCount = this.digits.length - dropCount;
    const kept = this.digits.slice(0, keepCount);
    const firstDropped = this.digits[keepCount];
    const restNonZero = this.digits.slice(keepCount + 1).some((d) => d !== 0);
    const lastKept = kept[kept.length - 1] ?? 0;
    const roundUp = BigDecimal.shouldRoundUp(
      this.isNegative,
      firstDropped,
      restNonZero,
      lastKept,
      roundingMode,
      true,
    );
    if (roundUp) {
      const inc = BigDecimal.magnitudeAdd(kept, [1]);
      return new BigDecimal(this.isNegative, inc, newScale);
    }
    return new BigDecimal(this.isNegative, kept, newScale);
  }

  round(targetPrecision: number, roundingMode: RoundingMode): BigDecimal {
    if (this.isZero || targetPrecision <= 0) return BigDecimal.zero;
    if (targetPrecision >= this.digits.length) return this;
    const newScale = this.scale - (this.digits.length - targetPrecision);
    return this.withScale(newScale, roundingMode);
  }

  pow(exponent: number, precision?: number, roundingMode: RoundingMode = 'halfDown'): BigDecimal {
    if (exponent === 0) return BigDecimal.one;
    if (exponent < 0) {
      const pos = this.pow(-exponent);
      return BigDecimal.one.divide(pos, precision ?? 16, roundingMode);
    }
    let result = BigDecimal.one;
    let base: BigDecimal = this;
    let exp = exponent;
    while (exp > 0) {
      if ((exp & 1) === 1) result = result.multiply(base);
      exp >>= 1;
      if (exp > 0) base = base.multiply(base);
    }
    if (precision !== undefined) return result.round(precision, roundingMode);
    return result;
  }

  sqrt(precision: number): BigDecimal {
    if (this.isZero) return BigDecimal.zero;
    const ctx = Math.max(precision, 1);
    let x0 = BigDecimal.zero;
    let x1 = this.divide(BigDecimal.two, ctx, 'halfDown');
    let iterations = 0;
    while (x0.compareTo(x1) !== 0 && iterations < ctx + 100) {
      x0 = x1;
      const quotient = this.divide(x0, ctx, 'halfDown');
      x1 = quotient.add(x0).divide(BigDecimal.two, ctx, 'halfDown');
      iterations++;
    }
    return x1;
  }

  toString(): string {
    if (this.isZero) return '0';
    const precisionCount = this.digits.length;
    const adjusted = precisionCount - this.scale - 1;
    const signPrefix = this.isNegative ? '-' : '';
    const allDigits = this.digits.join('');
    if (this.scale >= 0 && adjusted >= -6) {
      if (this.scale === 0) return signPrefix + allDigits;
      if (precisionCount <= this.scale) {
        return signPrefix + '0.' + '0'.repeat(this.scale - precisionCount) + allDigits;
      }
      const split = precisionCount - this.scale;
      return signPrefix + allDigits.slice(0, split) + '.' + allDigits.slice(split);
    }
    const first = allDigits[0];
    const rest = allDigits.slice(1);
    const mantissa = rest.length === 0 ? first : `${first}.${rest}`;
    const expSign = adjusted >= 0 ? '+' : '';
    return `${signPrefix}${mantissa}E${expSign}${adjusted}`;
  }

  toPlainStringWithoutTrailingZeros(): string {
    if (this.isZero) return '0';
    let intDigits: number[];
    let fracDigits: number[];
    if (this.scale >= 0) {
      if (this.digits.length <= this.scale) {
        intDigits = [0];
        fracDigits = new Array<number>(this.scale - this.digits.length).fill(0).concat(this.digits);
      } else {
        const split = this.digits.length - this.scale;
        intDigits = this.digits.slice(0, split);
        fracDigits = this.digits.slice(split);
      }
    } else {
      intDigits = this.digits.concat(new Array<number>(-this.scale).fill(0));
      fracDigits = [];
    }
    while (fracDigits.length > 0 && fracDigits[fracDigits.length - 1] === 0) {
      fracDigits.pop();
    }
    const intStr = intDigits.join('');
    const fracStr = fracDigits.length === 0 ? '' : '.' + fracDigits.join('');
    return (this.isNegative ? '-' : '') + intStr + fracStr;
  }

  private scaledDigits(targetScale: number): number[] {
    if (targetScale === this.scale) return this.digits;
    if (targetScale > this.scale) {
      return this.digits.concat(new Array<number>(targetScale - this.scale).fill(0));
    }
    const drop = this.scale - targetScale;
    if (drop >= this.digits.length) return [0];
    return this.digits.slice(0, this.digits.length - drop);
  }

  private truncateToInteger(): BigDecimal {
    if (this.scale <= 0) return this;
    if (this.scale >= this.digits.length) return BigDecimal.zero;
    const keep = this.digits.length - this.scale;
    return new BigDecimal(this.isNegative, this.digits.slice(0, keep), 0);
  }

  rawDivide(divisor: BigDecimal, workingScale: number): [BigDecimal, BigDecimal] {
    if (divisor.isZero || this.isZero) return [BigDecimal.zero, BigDecimal.zero];
    const resultNeg = this.isNegative !== divisor.isNegative;
    const shift = workingScale + divisor.scale - this.scale;
    let num = this.digits.slice();
    let den = divisor.digits.slice();
    if (shift > 0) {
      num = num.concat(new Array<number>(shift).fill(0));
    } else if (shift < 0) {
      den = den.concat(new Array<number>(-shift).fill(0));
    }
    const quotientDigits = new Array<number>(num.length).fill(0);
    let remainder: number[] = [];
    for (let i = 0; i < num.length; i++) {
      if (remainder.length === 0 && num[i] === 0) {
        quotientDigits[i] = 0;
        continue;
      }
      remainder.push(num[i]);
      while (remainder.length > 1 && remainder[0] === 0) remainder.shift();
      let qDigit = 0;
      if (BigDecimal.compareDigits(remainder, den) >= 0) {
        for (let d = 9; d >= 1; d--) {
          const product = BigDecimal.magnitudeMultiplySingle(den, d);
          if (BigDecimal.compareDigits(remainder, product) >= 0) {
            remainder = BigDecimal.magnitudeSubtract(remainder, product);
            qDigit = d;
            break;
          }
        }
      }
      quotientDigits[i] = qDigit;
    }
    const qBase = new BigDecimal(resultNeg, quotientDigits, workingScale);
    const hasRem = remainder.some((d) => d !== 0);
    return [qBase, hasRem ? BigDecimal.one : BigDecimal.zero];
  }

  private static magnitudeMultiplySingle(digits: number[], scalar: number): number[] {
    const result = new Array<number>(digits.length + 1).fill(0);
    let carry = 0;
    for (let i = digits.length - 1; i >= 0; i--) {
      const v = digits[i] * scalar + carry;
      result[i + 1] = v % 10;
      carry = Math.floor(v / 10);
    }
    result[0] = carry;
    return result;
  }

  private static compareMagnitude(a: BigDecimal, b: BigDecimal): number {
    if (a.isZero && b.isZero) return 0;
    if (a.isZero) return -1;
    if (b.isZero) return 1;
    const commonScale = Math.max(a.scale, b.scale);
    return BigDecimal.compareDigits(a.scaledDigits(commonScale), b.scaledDigits(commonScale));
  }

  private static compareDigits(a: number[], b: number[]): number {
    let ia = 0;
    while (ia < a.length && a[ia] === 0) ia++;
    let ib = 0;
    while (ib < b.length && b[ib] === 0) ib++;
    const lenA = a.length - ia;
    const lenB = b.length - ib;
    if (lenA !== lenB) return lenA < lenB ? -1 : 1;
    for (let k = 0; k < lenA; k++) {
      if (a[ia + k] !== b[ib + k]) return a[ia + k] < b[ib + k] ? -1 : 1;
    }
    return 0;
  }

  private static magnitudeAdd(a: number[], b: number[]): number[] {
    const maxLen = Math.max(a.length, b.length);
    const result = new Array<number>(maxLen + 1).fill(0);
    let carry = 0;
    let ia = a.length - 1;
    let ib = b.length - 1;
    let ir = maxLen;
    while (ir > 0) {
      const va = ia >= 0 ? a[ia] : 0;
      const vb = ib >= 0 ? b[ib] : 0;
      const sum = va + vb + carry;
      result[ir] = sum % 10;
      carry = Math.floor(sum / 10);
      ia--;
      ib--;
      ir--;
    }
    result[0] = carry;
    return result;
  }

  private static magnitudeSubtract(a: number[], b: number[]): number[] {
    const maxLen = Math.max(a.length, b.length);
    const result = new Array<number>(maxLen).fill(0);
    let borrow = 0;
    let ia = a.length - 1;
    let ib = b.length - 1;
    let ir = maxLen - 1;
    while (ir >= 0) {
      const va = ia >= 0 ? a[ia] : 0;
      const vb = ib >= 0 ? b[ib] : 0;
      let diff = va - vb - borrow;
      if (diff < 0) {
        diff += 10;
        borrow = 1;
      } else {
        borrow = 0;
      }
      result[ir] = diff;
      ia--;
      ib--;
      ir--;
    }
    return result;
  }

  private static shouldRoundUp(
    isNegative: boolean,
    firstDropped: number,
    restNonZero: boolean,
    lastKeptDigit: number,
    mode: RoundingMode,
    _remainderNonZero: boolean,
  ): boolean {
    const discardedAllZero = firstDropped === 0 && !restNonZero;
    switch (mode) {
      case 'unnecessary':
      case 'down':
        return false;
      case 'up':
        return !discardedAllZero;
      case 'ceiling':
        return isNegative ? false : !discardedAllZero;
      case 'floor':
        return isNegative ? !discardedAllZero : false;
      case 'halfUp':
      case 'halfDown':
      case 'halfEven':
        if (firstDropped > 5) return true;
        if (firstDropped < 5) return false;
        if (restNonZero) return true;
        if (mode === 'halfUp') return true;
        if (mode === 'halfDown') return false;
        return lastKeptDigit % 2 === 1;
    }
  }
}
