// SPDX-License-Identifier: GPL-3.0-only
// expression.ts - Expression preprocessor and cleaner ported from OpenCalcCore/Expression.swift

export interface CalculatorErrorState {
  divisionByZero: boolean;
  domainError: boolean;
  syntaxError: boolean;
  isInfinity: boolean;
  requireRealNumber: boolean;
  lastResultNegative: boolean;
}

export function createErrorState(): CalculatorErrorState {
  return {
    divisionByZero: false,
    domainError: false,
    syntaxError: false,
    isInfinity: false,
    requireRealNumber: false,
    lastResultNegative: false,
  };
}

export function resetErrorState(state: CalculatorErrorState): void {
  state.divisionByZero = false;
  state.domainError = false;
  state.syntaxError = false;
  state.isInfinity = false;
  state.requireRealNumber = false;
  state.lastResultNegative = false;
}

export function hasErrorState(state: CalculatorErrorState): boolean {
  return (
    state.divisionByZero ||
    state.domainError ||
    state.syntaxError ||
    state.isInfinity ||
    state.requireRealNumber
  );
}

export function primaryErrorMessage(state: CalculatorErrorState): string | null {
  if (state.syntaxError) return 'Syntax error';
  if (state.domainError) return 'Domain error';
  if (state.requireRealNumber) return 'Real number required';
  if (state.divisionByZero) return "Can't divide by 0";
  if (state.isInfinity) return 'Value too large';
  return null;
}

export class Expression {
  getCleanExpression(
    calculation: string,
    decimalSeparatorSymbol = '.',
    groupingSeparatorSymbol = ',',
    state: CalculatorErrorState = createErrorState(),
  ): string {
    let clean = this.replaceSymbolsFromCalculation(
      calculation,
      decimalSeparatorSymbol,
      groupingSeparatorSymbol,
    );
    clean = this.addMultiply(clean);
    if (clean.includes('√')) clean = this.formatSquare(clean);
    if (clean.includes('%')) {
      clean = this.getPercentString(clean, state);
      clean = clean.split('%').join('/100');
    }
    if (clean.includes('!')) {
      clean = this.formatFactorial(clean, state);
    }
    clean = this.addParenthesis(clean, state);
    return clean;
  }

  replaceSymbolsFromCalculation(
    calculation: string,
    decimalSeparatorSymbol: string,
    groupingSeparatorSymbol: string,
  ): string {
    let s = calculation;
    s = s.split('×').join('*');
    s = s.split('÷').join('/');
    s = s.split('log₂(').join('logtwo(');
    s = s.split('log(').join('logten(');
    s = s.split('E').join('*10^');
    s = s.split('exp').join('xp');
    s = s.split('cos⁻¹').join('arcco');
    s = s.split('sin⁻¹').join('arcsi');
    s = s.split('tan⁻¹').join('arcta');
    if (groupingSeparatorSymbol) {
      s = s.split(groupingSeparatorSymbol).join('');
    }
    if (decimalSeparatorSymbol && decimalSeparatorSymbol !== '.') {
      s = s.split(decimalSeparatorSymbol).join('.');
    }
    return s;
  }

  getPercentString(calculation: string, state: CalculatorErrorState): string {
    let result = calculation;
    let i = 0;
    let parenthesisLevel = 0;
    let subexpressionStart = -1;
    const opChars = '+-*/';

    while (i < result.length) {
      const ch = result[i];
      if (ch === '(') {
        if (parenthesisLevel === 0) subexpressionStart = i;
        parenthesisLevel++;
      } else if (ch === ')') {
        parenthesisLevel--;
        if (parenthesisLevel === 0 && subexpressionStart >= 0) {
          const sub = result.slice(subexpressionStart + 1, i);
          if (sub.includes('%')) {
            const processed = this.getPercentString(sub, state);
            result = result.slice(0, subexpressionStart + 1) + processed + result.slice(i);
            i = 0;
            continue;
          }
        }
      } else if (ch === '%') {
        if (i > 0 && result[i - 1] === ')') {
          let j = i - 2;
          let level = 1;
          while (j >= 0) {
            if (result[j] === ')') level++;
            else if (result[j] === '(') level--;
            if (level === 0) break;
            j--;
          }
          if (level !== 0 || j <= 0) {
            state.syntaxError = true;
            return result;
          }
          const factorialBase = result.slice(j + 1, i - 1);
          if (!factorialBase) {
            state.syntaxError = true;
            return result;
          }
          const prefixThroughJ = result.slice(0, j + 1);
          const operatorPos = this.lastIndexOfAny(prefixThroughJ, opChars);
          const suffix = result.slice(i + 1);
          if (operatorPos < 0) {
            result = prefixThroughJ + `((${factorialBase}!)/100)` + suffix;
          } else if (result[operatorPos] === '*' || result[operatorPos] === '/') {
            result = result.slice(0, operatorPos + 1) + `((${factorialBase}!)/100)` + suffix;
          } else {
            const base = result.slice(0, operatorPos).trim();
            if (!base) {
              state.syntaxError = true;
              return result;
            }
            const op = result[operatorPos];
            result = `${base}${op}${base}*((${factorialBase}!)/100)` + suffix;
          }
          i = 0;
          continue;
        } else if (i > 0 && result[i - 1] === ')') {
          let j = i - 2;
          let level = 1;
          while (j >= 0) {
            if (result[j] === ')') level++;
            else if (result[j] === '(') level--;
            if (level === 0) break;
            j--;
          }
          if (level !== 0 || j <= 0) {
            state.syntaxError = true;
            return result;
          }
          const subexpression = result.slice(j + 1, i - 1);
          const prefix = result.slice(0, j);
          const operatorPos = this.lastIndexOfAny(prefix, opChars);
          const suffix = result.slice(i + 1);
          if (operatorPos < 0) {
            result = prefix + `((${subexpression})/100)` + suffix;
          } else if (result[operatorPos] === '*' || result[operatorPos] === '/') {
            result = result.slice(0, operatorPos + 1) + `((${subexpression})/100)` + suffix;
          } else {
            const base = result.slice(0, operatorPos).trim();
            if (!base) {
              state.syntaxError = true;
              return result;
            }
            const op = result[operatorPos];
            result = `${base}${op}${base}*((${subexpression})/100)` + suffix;
          }
          i = 0;
          continue;
        } else {
          let start = i - 1;
          while (start >= 0 && (/[0-9.]/.test(result[start]))) start--;
          const prefix = result.slice(0, start + 1);
          const operatorPos = this.lastIndexOfAny(prefix, opChars);
          const suffix = result.slice(i + 1);
          if (operatorPos < 0) {
            const number = result.slice(start + 1, i);
            if (!number) {
              state.syntaxError = true;
              return result;
            }
            result = result.slice(0, start + 1) + `(${number}/100)` + suffix;
          } else if (result[operatorPos] === '*' || result[operatorPos] === '/') {
            const number = result.slice(operatorPos + 1, i);
            if (!number) {
              state.syntaxError = true;
              return result;
            }
            result = result.slice(0, operatorPos + 1) + `(${number}/100)` + suffix;
          } else {
            const base = result.slice(0, operatorPos).trim();
            const number = result.slice(operatorPos + 1, i);
            if (!base || !number) {
              state.syntaxError = true;
              return result;
            }
            const op = result[operatorPos];
            result = `${base}${op}${base}*(${number}/100)` + suffix;
          }
          i = 0;
          continue;
        }
      }
      i++;
    }
    if (parenthesisLevel !== 0) state.syntaxError = true;
    return result;
  }

  addParenthesis(calculation: string, state?: CalculatorErrorState): string {
    let clean = calculation;
    let open = 0;
    let close = 0;
    for (const ch of calculation) {
      if (ch === '(') open++;
      if (ch === ')') close++;
    }
    if (close < open) clean += ')'.repeat(open - close);
    if (close > open && state) state.syntaxError = true;
    return clean;
  }

  addMultiply(calculation: string): string {
    let clean = calculation;
    let i = 0;
    const functionsList = ['arcco', 'arcsi', 'arcta', 'cos', 'sin', 'tan', 'ln', 'log', 'xp'];
    while (i < clean.length) {
      const c = clean[i];
      if (c === '(') {
        if (i !== 0 && '.e0123456789)'.includes(clean[i - 1])) {
          clean = clean.slice(0, i) + '*' + clean.slice(i);
        }
      } else if (c === ')') {
        if (i + 1 < clean.length && '0123456789(.'.includes(clean[i + 1])) {
          clean = clean.slice(0, i + 1) + '*' + clean.slice(i + 1);
        }
      } else if (c === '!') {
        if (i + 1 < clean.length && '0123456789π('.includes(clean[i + 1])) {
          clean = clean.slice(0, i + 1) + '*' + clean.slice(i + 1);
        }
      } else if (c === '%') {
        if (i + 1 < clean.length && '0123456789π('.includes(clean[i + 1])) {
          clean = clean.slice(0, i + 1) + '*' + clean.slice(i + 1);
        }
      } else if (i - 1 >= 0 && c === '√') {
        if (!'+-/*('.includes(clean[i - 1])) {
          clean = clean.slice(0, i) + '*' + clean.slice(i);
        }
      } else if (c === 'π') {
        if (i + 1 < clean.length && '0123456789('.includes(clean[i + 1])) {
          clean = clean.slice(0, i + 1) + '*' + clean.slice(i + 1);
        }
        if (i - 1 >= 0 && '.%πe0123456789)'.includes(clean[i - 1])) {
          clean = clean.slice(0, i) + '*' + clean.slice(i);
        }
      } else if (c === 'e') {
        if (i + 1 < clean.length && 'π0123456789('.includes(clean[i + 1])) {
          clean = clean.slice(0, i + 1) + '*' + clean.slice(i + 1);
        }
        if (i - 1 >= 0 && '.%πe0123456789)'.includes(clean[i - 1])) {
          clean = clean.slice(0, i) + '*' + clean.slice(i);
        }
      } else if (i + 1 < clean.length) {
        const text = clean.slice(0, i + 1);
        for (const fn of functionsList) {
          if (text.endsWith(fn) && text.length !== fn.length) {
            const preceding = text[text.length - fn.length - 1];
            if (!'+-/*(^'.includes(preceding)) {
              const head = clean.slice(0, i - fn.length + 1);
              const tail = clean.slice(i + 1);
              clean = head + '*' + fn + tail;
              break;
            }
          }
        }
      }
      i++;
    }
    return clean;
  }

  formatSquare(calculation: string): string {
    let clean = calculation;
    let parenthesisOpened = 0;
    let i = 0;
    while (i < clean.length) {
      if (i < clean.length - 1) {
        if (parenthesisOpened > 0) {
          const next = clean[i + 1];
          if ('(*-/+^)'.includes(next)) {
            clean = clean.slice(0, i + 1) + ')' + clean.slice(i + 1);
            parenthesisOpened--;
          }
        }
        if (clean[i] === '√' && clean[i + 1] !== '(') {
          clean = clean.slice(0, i + 1) + '(' + clean.slice(i + 1);
          parenthesisOpened++;
        }
      }
      i++;
    }
    return clean.split('√').join('sqrt');
  }

  formatFactorial(calculation: string, state?: CalculatorErrorState): string {
    let i = calculation.length - 1;
    if (i <= 0) {
      if (state) state.syntaxError = true;
      return '';
    }
    let clean = calculation;
    while (i > 0) {
      let parenthesisOpened = 0;
      if (i < clean.length && clean[i] === '!') {
        if (clean[i - 1] === ')') {
          clean = clean.slice(0, i) + clean.slice(i + 1);
          let j = i;
          while (j > 0 && j <= clean.length) {
            const prev = clean[j - 1];
            if ('*/+^'.includes(prev) && parenthesisOpened === 0) break;
            if (prev === ')') parenthesisOpened++;
            if (prev !== ')') {
              if (prev === '(') parenthesisOpened--;
              if (parenthesisOpened === 0) {
                clean = clean.slice(0, j - 1) + 'F' + clean.slice(j - 1);
                break;
              }
            }
            j--;
          }
        } else {
          const prefix = clean.slice(0, i);
          const suffix = clean.slice(i + 1);
          clean = prefix + ')' + suffix;
          const tmp = i;
          while (i > 0 && i < clean.length && !'()*-/+^'.includes(clean[i - 1])) {
            const cur = clean[i];
            if (cur === ')') parenthesisOpened++;
            else if (cur === '(') parenthesisOpened--;
            while (
              i > 1 &&
              /[0-9.]/.test(clean[i - 1]) &&
              !'()*-/+^'.includes(clean[i - 2])
            ) {
              i--;
            }
            if (parenthesisOpened === 1) {
              clean = clean.slice(0, i - 1) + '(' + clean.slice(i - 1);
              clean = clean.slice(0, i - 1) + 'F' + clean.slice(i - 1);
            }
            i--;
          }
          i = tmp;
        }
      }
      i--;
    }
    return clean;
  }

  private lastIndexOfAny(text: string, chars: string): number {
    for (let i = text.length - 1; i >= 0; i--) {
      if (chars.includes(text[i])) return i;
    }
    return -1;
  }
}
