// SPDX-License-Identifier: GPL-3.0-only
// calculator.ts - High-precision expression evaluator ported from OpenCalcCore/Calculator.swift

import { BigDecimal } from './bigdecimal';
import { CalculatorErrorState, createErrorState } from './expression';

export class Calculator {
  private readonly numberPrecisionDecimal: number;

  constructor(numberPrecisionDecimal = 10) {
    this.numberPrecisionDecimal = numberPrecisionDecimal;
  }

  evaluate(
    equation: string,
    isDegreeModeActivated: boolean,
    state: CalculatorErrorState = createErrorState(),
  ): BigDecimal {
    const parser = new CalculatorParser(
      equation,
      this.numberPrecisionDecimal,
      isDegreeModeActivated,
      state,
      this,
    );
    const result = parser.parse();
    return result;
  }

  factorial(number: BigDecimal, state: CalculatorErrorState): BigDecimal {
    if (number.compareTo(BigDecimal.from(3000)) >= 0) {
      state.isInfinity = true;
      return BigDecimal.zero;
    }
    if (number.compareTo(BigDecimal.zero) < 0) {
      state.domainError = true;
      return BigDecimal.zero;
    }
    const doubleVal = number.doubleValue;
    const intVal = number.intValue;
    const decimalPart = doubleVal - intVal;
    if (decimalPart === 0.0) {
      if (intVal <= 1) return BigDecimal.one;
      let res = BigDecimal.one;
      for (let i = 2; i <= intVal; i++) {
        res = res.multiply(BigDecimal.from(i));
      }
      return res;
    }
    return this.gammaLanczos(number.add(BigDecimal.one));
  }

  gammaLanczos(x: BigDecimal): BigDecimal {
    const p = [
      676.5203681218851,
      -1259.1392167224028,
      771.3234287776531,
      -176.6150291621406,
      12.507343278686905,
      -0.13857109526572012,
      9.984369578019572e-6,
      1.5056327351493116e-7,
    ];
    const g = 7.0;
    const z = x.doubleValue - 1.0;
    let a = 0.9999999999998099;
    for (let i = 0; i < p.length; i++) {
      a += p[i] / (z + i + 1.0);
    }
    const t = z + g + 0.5;
    const firstPart = Math.sqrt(2.0 * Math.PI) * Math.pow(t, z + 0.5) * Math.exp(-t);
    return BigDecimal.fromDouble(firstPart * a, 64);
  }

  exponentiation(x: BigDecimal, parseFactor: BigDecimal, state: CalculatorErrorState): BigDecimal {
    let value = x;
    const intPart = parseFactor.intValue;
    const decimalPart = parseFactor.subtract(BigDecimal.from(intPart));
    if (value.isZero) {
      state.syntaxError = false;
      return BigDecimal.zero;
    }
    if (parseFactor.compareTo(BigDecimal.from(10000)) > 0) {
      state.isInfinity = true;
      return BigDecimal.zero;
    }
    if (value.compareTo(BigDecimal.zero) < 0 && !decimalPart.isZero) {
      state.requireRealNumber = true;
    } else if (parseFactor.compareTo(BigDecimal.zero) > 0) {
      const precision = Math.max(this.numberPrecisionDecimal + 20, 64);
      const intPower = value.pow(intPart, precision, 'halfDown');
      if (decimalPart.isZero) {
        value = intPower;
      } else {
        const decPowerDouble = Math.pow(value.doubleValue, decimalPart.doubleValue);
        if (!Number.isFinite(decPowerDouble)) {
          state.isInfinity = true;
          value = BigDecimal.zero;
        } else if (Number.isNaN(decPowerDouble)) {
          state.domainError = true;
          value = BigDecimal.zero;
        } else {
          value = intPower.multiply(BigDecimal.fromDouble(decPowerDouble));
        }
      }
      const valDouble = value.doubleValue;
      const dec = value.intValue;
      const fractional = valDouble - dec;
      if (
        (fractional > 0 && fractional < 1.0e-30) ||
        (fractional < 0 && -fractional < 1.0e-30)
      ) {
        if (Math.abs(valDouble) < 1e15) value = BigDecimal.from(dec);
      }
    } else {
      const absFactor = parseFactor.unaryMinus();
      const absIntPart = absFactor.intValue;
      const absDecimalPart = absFactor.subtract(BigDecimal.from(absIntPart));
      const precision = Math.max(this.numberPrecisionDecimal + 20, 64);
      const intPower = value.pow(absIntPart, precision, 'halfDown');
      let basePow: BigDecimal;
      if (absDecimalPart.isZero) {
        basePow = intPower;
      } else {
        const decDouble = Math.pow(value.doubleValue, absDecimalPart.doubleValue);
        basePow = intPower.multiply(BigDecimal.fromDouble(decDouble));
      }
      if (basePow.isZero) {
        state.divisionByZero = true;
        value = BigDecimal.zero;
      } else {
        value = BigDecimal.one.divide(
          basePow,
          Math.max(this.numberPrecisionDecimal + 16, 32),
          'halfDown',
        );
      }
    }
    return value;
  }
}

class CalculatorParser {
  private readonly chars: string[];
  private readonly length: number;
  private readonly numberPrecisionDecimal: number;
  private readonly isDegreeModeActivated: boolean;
  private readonly state: CalculatorErrorState;
  private readonly calculator: Calculator;
  private pos = -1;
  private ch = '\0';
  private readonly maxDoubleString = '1.7976931348623157E308';

  constructor(
    equation: string,
    numberPrecisionDecimal: number,
    isDegreeModeActivated: boolean,
    initialState: CalculatorErrorState,
    calculator: Calculator,
  ) {
    this.chars = equation.split('');
    this.length = this.chars.length;
    this.numberPrecisionDecimal = numberPrecisionDecimal;
    this.isDegreeModeActivated = isDegreeModeActivated;
    this.state = initialState;
    this.calculator = calculator;
  }

  parse(): BigDecimal {
    this.nextChar();
    const x = this.parseExpression();
    if (this.pos < this.length) this.state.syntaxError = true;
    return x;
  }

  private nextChar(): void {
    this.pos++;
    this.ch = this.pos < this.length ? this.chars[this.pos] : '\0';
  }

  private eat(target: string): boolean {
    while (this.ch === ' ') this.nextChar();
    if (this.ch === target) {
      this.nextChar();
      return true;
    }
    return false;
  }

  private parseExpression(): BigDecimal {
    let x = this.parseTerm();
    for (;;) {
      if (this.eat('+')) x = x.add(this.parseTerm());
      else if (this.eat('-')) x = x.subtract(this.parseTerm());
      else return x;
    }
  }

  private parseTerm(): BigDecimal {
    let x = this.parseFactor();
    for (;;) {
      if (this.eat('*')) {
        x = x.multiply(this.parseFactor());
      } else if (this.eat('#')) {
        const denom = this.parseFactor();
        if (denom.isZero) {
          this.state.divisionByZero = true;
          x = BigDecimal.zero;
        } else {
          x = x.rem(denom);
        }
      } else if (this.eat('/')) {
        const denom = this.parseFactor();
        const denomFloat = denom.doubleValue;
        if (denom.isZero || denomFloat === 0.0 || denomFloat === -2.4492935982947064e-16) {
          this.state.divisionByZero = true;
          x = BigDecimal.zero;
        } else {
          const baseScale = Math.max(x.encodedScale - denom.encodedScale, 0);
          const [q, rem] = x.rawDivide(denom, baseScale);
          if (rem.isZero) {
            x = q;
          } else {
            let exactQ: BigDecimal | null = null;
            for (let extra = 1; extra <= 20; extra++) {
              const [q2, rem2] = x.rawDivide(denom, baseScale + extra);
              if (rem2.isZero) {
                exactQ = q2;
                break;
              }
            }
            x = exactQ ?? x.divide(denom, this.numberPrecisionDecimal, 'halfDown');
          }
        }
      } else {
        return x;
      }
    }
  }

  private parseFactor(): BigDecimal {
    if (this.eat('+')) return this.parseFactor().plus();
    if (this.eat('-')) return this.parseFactor().unaryMinus();
    let x: BigDecimal;
    const startPos = this.pos;
    if (this.eat('(')) {
      x = this.parseExpression();
      if (!this.eat(')')) {
        x = BigDecimal.zero;
        this.state.syntaxError = true;
      }
    } else if ((this.ch >= '0' && this.ch <= '9') || this.ch === '.') {
      while ((this.ch >= '0' && this.ch <= '9') || this.ch === '.') this.nextChar();
      const numStr = this.chars.slice(startPos, this.pos).join('');
      const dots = numStr.split('.').length - 1;
      if (dots > 1 || numStr === '.') {
        x = BigDecimal.zero;
        this.state.syntaxError = true;
      } else {
        x = BigDecimal.from(numStr);
      }
    } else if (this.eat('e')) {
      x = BigDecimal.fromDouble(Math.E);
    } else if (this.eat('π')) {
      x = BigDecimal.fromDouble(Math.PI);
    } else if (this.ch >= 'a' && this.ch <= 'z') {
      while (this.ch >= 'a' && this.ch <= 'z') this.nextChar();
      const funcName = this.chars.slice(startPos, this.pos).join('');
      if (this.eat('(')) {
        x = this.parseExpression();
        if (!this.eat(')')) x = this.parseFactor();
      } else {
        x = this.parseFactor();
      }
      x = this.applyFunction(funcName, x);
    } else {
      x = BigDecimal.zero;
      this.state.syntaxError = true;
    }
    if (this.eat('^')) {
      x = this.calculator.exponentiation(x, this.parseFactor(), this.state);
    }
    return x;
  }

  private applyFunction(funcName: string, input: BigDecimal): BigDecimal {
    let x = input;
    const maxD = BigDecimal.from(this.maxDoubleString);
    switch (funcName) {
      case 'sqrt':
        if (x.compareTo(BigDecimal.zero) >= 0) {
          const maxPrecision = Math.min(x.toString().length + 50, 1000);
          x = x.sqrt(maxPrecision);
        } else {
          this.state.requireRealNumber = true;
        }
        break;
      case 'F':
      case 'factorial': {
        if (x.compareTo(BigDecimal.from(3000)) >= 0) {
          this.state.isInfinity = true;
          x = BigDecimal.zero;
        } else if (x.compareTo(BigDecimal.zero) < 0) {
          this.state.domainError = true;
          x = BigDecimal.zero;
        } else {
          const intVal = x.intValue;
          const decimalPart = x.doubleValue - intVal;
          if (decimalPart === 0.0) {
            if (intVal <= 1) {
              x = BigDecimal.one;
            } else {
              let fact = BigDecimal.one;
              for (let i = 2; i <= intVal; i++) fact = fact.multiply(BigDecimal.from(i));
              x = fact;
            }
          } else {
            x = this.calculator.gammaLanczos(x.add(BigDecimal.one));
          }
        }
        break;
      }
      case 'ln':
        if (x.compareTo(maxD) > 0) {
          this.state.isInfinity = true;
          x = BigDecimal.zero;
        } else if (x.compareTo(BigDecimal.zero) <= 0) {
          this.state.domainError = true;
          x = BigDecimal.zero;
        } else {
          x = BigDecimal.fromDouble(Math.log(x.doubleValue));
        }
        break;
      case 'logtwo':
        if (x.compareTo(maxD) > 0) {
          this.state.isInfinity = true;
          x = BigDecimal.zero;
        } else if (x.compareTo(BigDecimal.zero) <= 0) {
          this.state.domainError = true;
          x = BigDecimal.zero;
        } else {
          x = BigDecimal.fromDouble(Math.log2(x.doubleValue));
        }
        break;
      case 'logten':
        if (x.compareTo(maxD) > 0) {
          this.state.isInfinity = true;
          x = BigDecimal.zero;
        } else if (x.compareTo(BigDecimal.zero) <= 0) {
          this.state.domainError = true;
          x = BigDecimal.zero;
        } else {
          x = BigDecimal.fromDouble(Math.log10(x.doubleValue));
        }
        break;
      case 'xp':
        x = this.calculator.exponentiation(BigDecimal.fromDouble(Math.E), x, this.state);
        break;
      case 'sin':
        if (x.compareTo(maxD) > 0) {
          this.state.isInfinity = true;
          x = BigDecimal.zero;
        } else {
          const angle = this.isDegreeModeActivated ? (x.doubleValue / 180) * Math.PI : x.doubleValue;
          const res = Math.sin(angle);
          x = res > 0 && res < 1e-14 ? BigDecimal.zero : BigDecimal.fromDouble(res);
        }
        break;
      case 'cos':
        if (x.compareTo(maxD) > 0) {
          this.state.isInfinity = true;
          x = BigDecimal.zero;
        } else {
          const angle = this.isDegreeModeActivated ? (x.doubleValue / 180) * Math.PI : x.doubleValue;
          const res = Math.cos(angle);
          x = res > 0 && res < 1e-14 ? BigDecimal.zero : BigDecimal.fromDouble(res);
        }
        break;
      case 'tan':
        if (x.compareTo(maxD) > 0) {
          this.state.isInfinity = true;
          x = BigDecimal.zero;
        } else if ((x.doubleValue * 180) / Math.PI === 90.0) {
          this.state.domainError = true;
          x = BigDecimal.zero;
        } else {
          const angle = this.isDegreeModeActivated ? (x.doubleValue / 180) * Math.PI : x.doubleValue;
          const res = Math.tan(angle);
          x = res > 0 && res < 1e-14 ? BigDecimal.zero : BigDecimal.fromDouble(res);
        }
        break;
      case 'arcsi': {
        const d = x.doubleValue;
        if (Math.abs(d) > 1.0) {
          this.state.domainError = true;
          x = BigDecimal.zero;
        } else {
          const res = this.isDegreeModeActivated ? (Math.asin(d) * 180) / Math.PI : Math.asin(d);
          x = res > 0 && res < 1e-14 ? BigDecimal.zero : BigDecimal.fromDouble(res);
        }
        break;
      }
      case 'arcco': {
        const d = x.doubleValue;
        if (Math.abs(d) > 1.0) {
          this.state.domainError = true;
          x = BigDecimal.zero;
        } else {
          const res = this.isDegreeModeActivated ? (Math.acos(d) * 180) / Math.PI : Math.acos(d);
          x = res > 0 && res < 1e-14 ? BigDecimal.zero : BigDecimal.fromDouble(res);
        }
        break;
      }
      case 'arcta':
        if (x.compareTo(maxD) > 0) {
          this.state.isInfinity = true;
          x = BigDecimal.zero;
        } else {
          const res = this.isDegreeModeActivated
            ? (Math.atan(x.doubleValue) * 180) / Math.PI
            : Math.atan(x.doubleValue);
          x = res > 0 && res < 1e-14 ? BigDecimal.zero : BigDecimal.fromDouble(res);
        }
        break;
      default:
        this.state.syntaxError = true;
    }
    return x;
  }
}
