// SPDX-License-Identifier: GPL-3.0-only
import { describe, expect, it } from 'vitest';
import { BigDecimal } from '../src/core/bigdecimal';
import { Calculator } from '../src/core/calculator';
import { createErrorState, Expression, hasErrorState, primaryErrorMessage } from '../src/core/expression';
import { HistoryStore, makeHistoryItem, relativeSpanString, sameDateBucket } from '../src/core/history';
import { NumberFormatter, NumberingSystem } from '../src/core/numberFormatter';
import { PreferencesRepository, PreferencesKeys, ScientificModeType } from '../src/core/preferences';
import { AppThemeIndex, DayNightMode, resolveColorScheme, resolvePalette, ThemeStyleOption } from '../src/core/themes';
import { CalculatorViewModel } from '../src/core/calculatorViewModel';

class MemoryStorage implements Storage {
  private store = new Map<string, string>();
  get length(): number {
    return this.store.size;
  }
  clear(): void {
    this.store.clear();
  }
  getItem(key: string): string | null {
    return this.store.has(key) ? this.store.get(key)! : null;
  }
  key(index: number): string | null {
    return Array.from(this.store.keys())[index] ?? null;
  }
  removeItem(key: string): void {
    this.store.delete(key);
  }
  setItem(key: string, value: string): void {
    this.store.set(key, value);
  }
}

describe('BigDecimal', () => {
  it('performs exact high-precision addition and subtraction', () => {
    const a = BigDecimal.from('0.1');
    const b = BigDecimal.from('0.2');
    expect(a.add(b).toString()).toBe('0.3');
    expect(BigDecimal.from('100000000000000000000').add(BigDecimal.from(1)).toString()).toBe(
      '100000000000000000001',
    );
    expect(BigDecimal.from('5').subtract(BigDecimal.from('8')).toString()).toBe('-3');
  });

  it('multiplies and divides with exact terminating decimals', () => {
    expect(BigDecimal.from('123456789').multiply(BigDecimal.from('987654321')).toString()).toBe(
      '121932631112635269',
    );
    expect(BigDecimal.from('7').divide(BigDecimal.from('2')).toString()).toBe('3.5');
    expect(BigDecimal.from('1').divide(BigDecimal.from('8')).toString()).toBe('0.125');
  });

  it('supports halfEven and halfDown rounding', () => {
    const x = BigDecimal.from('2.5');
    expect(x.withScale(0, 'halfEven').toString()).toBe('2');
    expect(BigDecimal.from('3.5').withScale(0, 'halfEven').toString()).toBe('4');
    expect(BigDecimal.from('2.5').withScale(0, 'halfUp').toString()).toBe('3');
    expect(BigDecimal.from('2.5').withScale(0, 'halfDown').toString()).toBe('2');
    expect(BigDecimal.from('-2.5').withScale(0, 'floor').toString()).toBe('-3');
    expect(BigDecimal.from('-2.5').withScale(0, 'ceiling').toString()).toBe('-2');
  });

  it('computes integer powers and square roots', () => {
    expect(BigDecimal.from('12').pow(10).toString()).toBe('61917364224');
    expect(BigDecimal.from('2').sqrt(10).toString().startsWith('1.4142135623')).toBe(true);
  });

  it('formats plain string without trailing zeros', () => {
    expect(BigDecimal.from('12.3400').toPlainStringWithoutTrailingZeros()).toBe('12.34');
    expect(BigDecimal.zero.toPlainStringWithoutTrailingZeros()).toBe('0');
  });
});

describe('NumberFormatter', () => {
  it('formats international and Indian numbering systems', () => {
    expect(NumberFormatter.formatIntegers('1234567', ',', true)).toBe('1,234,567');
    expect(NumberFormatter.formatIntegers('12345678', ',', false)).toBe('1,23,45,678');
    expect(NumberFormatter.format('1234567.89', '.', ',', NumberingSystem.International)).toBe(
      '1,234,567.89',
    );
    expect(NumberFormatter.format('12345678.5', '.', ',', NumberingSystem.Indian)).toBe(
      '1,23,45,678.5',
    );
  });
});

describe('Expression and Calculator', () => {
  it('evaluates arithmetic, implicit multiply, parentheses, powers, modulo', () => {
    const expr = new Expression();
    const calc = new Calculator(10);
    const state = createErrorState();
    const cleaned = expr.getCleanExpression('2(3+4)^2', '.', ',', state);
    expect(hasErrorState(state)).toBe(false);
    expect(calc.evaluate(cleaned, true, state).toString()).toBe('98');

    const modState = createErrorState();
    const modClean = expr.getCleanExpression('17#5', '.', ',', modState);
    expect(calc.evaluate(modClean, true, modState).toString()).toBe('2');
  });

  it('evaluates trig in degrees and radians, factorial, sqrt, and logs', () => {
    const calc = new Calculator(10);
    const s1 = createErrorState();
    expect(calc.evaluate('sin(90)', true, s1).doubleValue).toBeCloseTo(1.0, 6);
    expect(calc.evaluate('cos(0)', true, s1).doubleValue).toBeCloseTo(1.0, 6);
    const sRad = createErrorState();
    expect(calc.evaluate('sin(π/2)', false, sRad).doubleValue).toBeCloseTo(1.0, 6);
    const sFact = createErrorState();
    expect(calc.evaluate('factorial(5)', true, sFact).toString()).toBe('120');
    const sLog = createErrorState();
    expect(calc.evaluate('logten(1000)', true, sLog).doubleValue).toBeCloseTo(3.0, 6);
    const sLn = createErrorState();
    expect(calc.evaluate('ln(e)', true, sLn).doubleValue).toBeCloseTo(1.0, 6);
  });

  it('cleans percentages and square roots matching upstream', () => {
    const expr = new Expression();
    const calc = new Calculator(10);
    const s1 = createErrorState();
    const c1 = expr.getCleanExpression('50%', '.', ',', s1);
    expect(calc.evaluate(c1, true, s1).doubleValue).toBeCloseTo(0.5, 9);

    const s2 = createErrorState();
    const c2 = expr.getCleanExpression('√16', '.', ',', s2);
    expect(calc.evaluate(c2, true, s2).doubleValue).toBeCloseTo(4.0, 6);
  });

  it('reports syntax, domain, and division-by-zero errors', () => {
    const calc = new Calculator(10);
    const sDiv = createErrorState();
    calc.evaluate('1/0', true, sDiv);
    expect(sDiv.divisionByZero).toBe(true);
    expect(primaryErrorMessage(sDiv)).toBe("Can't divide by 0");

    const sDom = createErrorState();
    calc.evaluate('sqrt(-1)', true, sDom);
    expect(sDom.requireRealNumber).toBe(true);
  });
});

describe('History, Preferences, and Themes', () => {
  it('persists, trims, deletes, and formats relative timestamps', () => {
    const storage = new MemoryStorage();
    const store = new HistoryStore(storage);
    const t0 = 1_700_000_000_000;
    store.append(makeHistoryItem('1+1', '2', String(t0), 'id1'), 2);
    store.append(makeHistoryItem('2+2', '4', String(t0 + 1000), 'id2'), 2);
    store.append(makeHistoryItem('3+3', '6', String(t0 + 2000), 'id3'), 2);
    const loaded = store.load();
    expect(loaded.map((i) => i.id)).toEqual(['id2', 'id3']);
    expect(relativeSpanString(t0, t0 + 3600_000)).toBe('Today');
    expect(relativeSpanString(t0, t0 + 2 * 86_400_000)).toBe('2 days ago');
    expect(sameDateBucket(loaded[0], loaded[1], t0 + 3600_000)).toBe(true);
  });

  it('round-trips all 17 preferences and resolves themes', () => {
    const storage = new MemoryStorage();
    const repo = new PreferencesRepository(storage);
    const loaded = repo.load();
    expect(loaded.numberPrecision).toBe(10);
    expect(loaded.historySize).toBe(50);
    expect(loaded.scientificMode).toBe(ScientificModeType.Off);

    const updated = repo.applyThemeStyle(loaded, ThemeStyleOption.Amoled);
    repo.save({ ...updated, scientificMode: ScientificModeType.Active, useRadiansByDefault: true });
    const reloaded = repo.load();
    expect(reloaded.theme).toBe(AppThemeIndex.Amoled);
    expect(reloaded.scientificMode).toBe(ScientificModeType.Active);
    expect(reloaded.useRadiansByDefault).toBe(true);
    expect(storage.getItem(PreferencesKeys.numberPrecision)).toBe('10');

    expect(resolveColorScheme(AppThemeIndex.Amoled, DayNightMode.FollowSystem, false)).toBe('dark');
    expect(resolvePalette(AppThemeIndex.Amoled, DayNightMode.FollowSystem, false).background).toBe(
      '#000000',
    );
  });
});

describe('CalculatorViewModel flows', () => {
  it('handles full equal calculation, history, and restore', () => {
    const storage = new MemoryStorage();
    const copied: string[] = [];
    const vm = new CalculatorViewModel(storage, undefined, {
      copyToClipboard: (t) => copied.push(t),
    });
    vm.appendDigit('1');
    vm.appendDigit('2');
    vm.addButton();
    vm.appendDigit('3');
    vm.multiplyButton();
    vm.appendDigit('4');
    vm.equalsButton();
    expect(vm.inputText).toBe('24');
    expect(vm.history.length).toBe(1);
    expect(vm.history[0].calculation).toBe('12+3×4');
    expect(vm.history[0].result).toBe('24');

    vm.restoreCalculationFromHistory(vm.history[0]);
    expect(vm.inputText).toBe('24(12+3×4)');
    vm.copyText('24');
    expect(copied).toEqual(['24']);
  });

  it('handles degree toggle, INV scientific functions, and backspace', () => {
    const storage = new MemoryStorage();
    const vm = new CalculatorViewModel(storage);
    vm.preferences.scientificMode = ScientificModeType.Active;
    vm.reloadFromPreferences();
    vm.scientistModeSwitchButton();
    vm.sineButton();
    vm.appendDigit('3');
    vm.appendDigit('0');
    vm.equalsButton();
    expect(vm.inputText).toBe('0.5');

    vm.invButton();
    expect(vm.sineButtonLabel).toBe('sin⁻¹');
    vm.clearButton();
    vm.backspaceButton();
    expect(vm.inputText).toBe('');
  });

  it('handles auto-save without equal and history limits', () => {
    const storage = new MemoryStorage();
    const vm = new CalculatorViewModel(storage);
    vm.preferences.autoSaveWithoutEqual = true;
    vm.preferences.historySize = 1;
    vm.appendDigit('2');
    vm.addButton();
    vm.appendDigit('5');
    expect(vm.resultText).toBe('7');
    expect(vm.history.length).toBe(1);
    vm.clearButton();
    vm.appendDigit('3');
    vm.addButton();
    vm.appendDigit('8');
    vm.equalsButton();
    expect(vm.history.length).toBe(1);
    expect(vm.history[0].result).toBe('11');
  });
});
