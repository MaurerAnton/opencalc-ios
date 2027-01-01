// SPDX-License-Identifier: GPL-3.0-only
// numberFormatter.ts - Number grouping and formatting ported from OpenCalcCore/NumberFormatter.swift

export enum NumberingSystem {
  International = 0,
  Indian = 1,
}

export class NumberFormatter {
  static format(
    text: string,
    decimalSeparatorSymbol = '.',
    groupingSeparatorSymbol = ',',
    numberingSystem: NumberingSystem = NumberingSystem.International,
  ): string {
    const textNoSeparator = NumberFormatter.removeSeparators(text, groupingSeparatorSymbol);
    const numbersList = NumberFormatter.extractString(textNoSeparator, decimalSeparatorSymbol);
    const numbersWithSeparators = NumberFormatter.addSeparators(
      numbersList,
      decimalSeparatorSymbol,
      groupingSeparatorSymbol,
      numberingSystem,
    );
    return numbersWithSeparators.join('');
  }

  static extractString(text: string, decimalSeparatorSymbol: string): string[] {
    const result: string[] = [];
    let currentNumber = '';
    for (const char of text) {
      if (/\d/.test(char) || (decimalSeparatorSymbol.length > 0 && char === decimalSeparatorSymbol)) {
        currentNumber += char;
      } else {
        if (currentNumber.length > 0) {
          result.push(currentNumber);
          currentNumber = '';
        }
        result.push(char);
      }
    }
    if (currentNumber.length > 0) result.push(currentNumber);
    return result;
  }

  private static addSeparators(
    numbersList: string[],
    decimalSeparatorSymbol: string,
    groupingSeparatorSymbol: string,
    numberingSystem: NumberingSystem,
  ): string[] {
    return numbersList.map((item) => {
      if (decimalSeparatorSymbol.length > 0 && item.includes(decimalSeparatorSymbol)) {
        if (item.startsWith(decimalSeparatorSymbol)) return item;
        const decIndex = item.indexOf(decimalSeparatorSymbol);
        const integersPart = item.slice(0, decIndex);
        const fractions = item.slice(decIndex + decimalSeparatorSymbol.length);
        return (
          NumberFormatter.formatIntegers(
            integersPart,
            groupingSeparatorSymbol,
            numberingSystem === NumberingSystem.International,
          ) +
          decimalSeparatorSymbol +
          fractions
        );
      }
      return NumberFormatter.formatIntegers(
        item,
        groupingSeparatorSymbol,
        numberingSystem === NumberingSystem.International,
      );
    });
  }

  static formatIntegers(
    integers: string,
    groupingSeparatorSymbol: string,
    isInternational: boolean,
  ): string {
    if (isInternational) {
      const reversed = integers.split('').reverse().join('');
      const chunks: string[] = [];
      for (let i = 0; i < reversed.length; i += 3) {
        chunks.push(reversed.slice(i, i + 3));
      }
      return chunks.join(groupingSeparatorSymbol).split('').reverse().join('');
    }
    return NumberFormatter.formatIndianNumberingSystem(integers);
  }

  private static removeSeparators(text: string, groupingSeparatorSymbol: string): string {
    if (!groupingSeparatorSymbol) return text;
    return text.split(groupingSeparatorSymbol).join('');
  }

  static formatIndianNumberingSystem(numberStr: string): string {
    const isNegative = numberStr.startsWith('-');
    const numberWithoutSign = isNegative ? numberStr.slice(1) : numberStr;
    const numberParts = numberWithoutSign.split('.');
    const integerPart = numberParts[0] ?? '';
    const decimalPart = numberParts.length > 1 ? numberParts[1] : '';
    const chars = integerPart.split('');
    const length = chars.length;
    let result = '';
    let count = 0;
    for (let i = length - 1; i >= 0; i--) {
      result += chars[i];
      count++;
      if (count === 3 && i !== 0) {
        result += ',';
        count = 0;
      } else if (count === 2 && i !== 0 && length - i > 3) {
        result += ',';
        count = 0;
      }
    }
    const formattedIntegerPart = result.split('').reverse().join('');
    const formattedNumber =
      decimalPart.length === 0 ? formattedIntegerPart : `${formattedIntegerPart}.${decimalPart}`;
    return isNegative ? `-${formattedNumber}` : formattedNumber;
  }
}
