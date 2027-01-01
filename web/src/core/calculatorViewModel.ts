// SPDX-License-Identifier: GPL-3.0-only
// calculatorViewModel.ts - State management & calculator UI logic ported from OpenCalcCore/CalculatorViewModel.swift

import { BigDecimal } from './bigdecimal';
import { Calculator } from './calculator';
import {
  CalculatorErrorState,
  Expression,
  createErrorState,
  hasErrorState,
  primaryErrorMessage,
} from './expression';
import {
  HistoryItem,
  HistoryStore,
  KeyValueStore,
  generateId,
  makeHistoryItem,
} from './history';
import { NumberFormatter, NumberingSystem } from './numberFormatter';
import {
  AppPreferences,
  DEFAULT_PREFERENCES,
  HistorySizeOption,
  HISTORY_SIZE_OPTIONS,
  PreferencesRepository,
  ScientificModeType,
} from './preferences';

export interface CalculatorUiCallbacks {
  triggerHaptic?: () => void;
  copyToClipboard?: (text: string) => void;
  nowMillis?: () => number;
}

export class CalculatorViewModel {
  inputText = '';
  cursorPosition = 0;
  resultText = '';
  isError = false;
  isDegreeModeActivated: boolean;
  isInvActive = false;
  isScientificModeExpanded = false;
  isHistoryExpanded = false;
  history: HistoryItem[] = [];
  lastCopiedToast: string | null = null;

  preferences: AppPreferences;
  private readonly expression = new Expression();
  private readonly historyStore: HistoryStore;
  private readonly preferencesRepo: PreferencesRepository;
  private readonly callbacks: CalculatorUiCallbacks;

  private calculationResult: BigDecimal = BigDecimal.zero;
  lastState: CalculatorErrorState = createErrorState();
  private isEqualLastAction = false;
  private isStillSameCalculationAutoSave = false;
  private lastHistoryElementId = '';

  constructor(
    storage: Storage,
    prefsRepo?: PreferencesRepository,
    callbacks: CalculatorUiCallbacks = {},
  ) {
    this.preferencesRepo = prefsRepo ?? new PreferencesRepository(storage);
    this.preferences = this.preferencesRepo.load();
    this.historyStore = new HistoryStore(storage);
    this.callbacks = callbacks;
    this.isDegreeModeActivated = !this.preferences.useRadiansByDefault;
    this.history = this.historyStore.load();
    this.configureInitialState();
  }

  private configureInitialState(): void {
    this.isScientificModeExpanded = this.preferences.scientificMode === ScientificModeType.Active;
    if (this.preferences.historySize > 0) this.trimHistoryToLimit();
  }

  get decimalSeparatorSymbol(): string {
    return '.';
  }

  get groupingSeparatorSymbol(): string {
    return ',';
  }

  get numberingSystem(): NumberingSystem {
    return this.preferences.numberingSystem;
  }

  get numberPrecision(): number {
    return this.preferences.numberPrecision;
  }

  get historySize(): number {
    return this.preferences.historySize;
  }

  get isHistoryEnabled(): boolean {
    return this.historySize !== 0;
  }

  get scientificControlsVisible(): boolean {
    return this.preferences.scientificMode !== ScientificModeType.Off;
  }

  get degreeBadgeLabel(): string {
    return this.isDegreeModeActivated ? 'DEG' : 'RAD';
  }

  get degreeButtonLabel(): string {
    return this.isDegreeModeActivated ? 'RAD' : 'DEG';
  }

  get squareButtonLabel(): string {
    if (!this.isInvActive) return '√';
    return this.preferences.addModuloButton ? '#' : 'x²';
  }

  get sineButtonLabel(): string {
    return this.isInvActive ? 'sin⁻¹' : 'sin';
  }

  get cosineButtonLabel(): string {
    return this.isInvActive ? 'cos⁻¹' : 'cos';
  }

  get tangentButtonLabel(): string {
    return this.isInvActive ? 'tan⁻¹' : 'tan';
  }

  get naturalLogarithmButtonLabel(): string {
    return this.isInvActive ? 'e^' : 'ln';
  }

  get logarithmButtonLabel(): string {
    return this.isInvActive ? '10^' : 'log';
  }

  get log2ButtonLabel(): string {
    return this.isInvActive ? '2^' : 'log₂';
  }

  private triggerHapticIfEnabled(): void {
    if (this.preferences.vibrationMode) this.callbacks.triggerHaptic?.();
  }

  copyText(text: string): void {
    this.callbacks.copyToClipboard?.(text);
    this.lastCopiedToast = text;
  }

  updateInputDisplay(): void {
    const formatted = NumberFormatter.format(
      this.inputText,
      this.decimalSeparatorSymbol,
      this.groupingSeparatorSymbol,
      this.numberingSystem,
    );
    const clamped = Math.min(Math.max(this.cursorPosition, 0), formatted.length);
    this.inputText = formatted;
    this.cursorPosition = clamped;
  }

  updateDisplay(value: string, cursor?: number): void {
    this.cursorPosition = Math.min(Math.max(cursor ?? this.cursorPosition, 0), this.inputText.length);
    const valueNoSeparators = this.groupingSeparatorSymbol
      ? value.split(this.groupingSeparatorSymbol).join('')
      : value;
    const isValueInt = /^-?\d+$/.test(valueNoSeparators);

    if (this.isEqualLastAction) {
      if (isValueInt || value === this.decimalSeparatorSymbol) {
        this.inputText = '';
        this.cursorPosition = 0;
      } else {
        this.cursorPosition = this.inputText.length;
      }
      this.isEqualLastAction = false;
    }

    this.triggerHapticIfEnabled();

    const formerValue = this.inputText;
    const safeCursor = Math.min(Math.max(this.cursorPosition, 0), formerValue.length);
    const leftValue = formerValue.slice(0, safeCursor);
    const leftFormatted = NumberFormatter.format(
      leftValue,
      this.decimalSeparatorSymbol,
      this.groupingSeparatorSymbol,
      this.numberingSystem,
    );
    const rightValue = formerValue.slice(safeCursor);
    const newValue = leftValue + value + rightValue;
    const newValueFormatted = NumberFormatter.format(
      newValue,
      this.decimalSeparatorSymbol,
      this.groupingSeparatorSymbol,
      this.numberingSystem,
    );

    this.inputText = newValueFormatted;
    if (isValueInt) {
      const cursorOffset = newValueFormatted.length - newValue.length;
      this.cursorPosition = Math.min(safeCursor + value.length + cursorOffset, newValueFormatted.length);
    } else {
      const desired = leftFormatted.length + value.length;
      this.cursorPosition = Math.max(0, Math.min(desired, newValueFormatted.length));
    }
    this.updateResultDisplay();
  }

  appendDigit(digit: string): void {
    this.updateDisplay(digit);
  }

  appendZero(): void {
    this.updateDisplay('0');
  }

  appendDoubleZero(): void {
    this.updateDisplay('00');
  }

  appendTripleZero(): void {
    this.updateDisplay('000');
  }

  pointButton(): void {
    const pos = Math.min(Math.max(this.cursorPosition, 0), this.inputText.length);
    let currentNumber = '';
    if (this.inputText.length > 0) {
      let startPosition = 0;
      let endPosition = 0;
      if (pos > 0) {
        startPosition = pos;
        while (startPosition > 0) {
          const prev = this.inputText[startPosition - 1];
          if (
            /\d/.test(prev) ||
            prev === this.decimalSeparatorSymbol ||
            prev === this.groupingSeparatorSymbol
          ) {
            startPosition--;
          } else {
            break;
          }
        }
      }
      if (pos === this.inputText.length) {
        endPosition = this.inputText.length;
      }
      if (pos < this.inputText.length) {
        endPosition = pos !== 0 ? pos : 0;
        while (endPosition < this.inputText.length) {
          const cur = this.inputText[endPosition];
          if (
            /\d/.test(cur) ||
            cur === this.decimalSeparatorSymbol ||
            cur === this.groupingSeparatorSymbol
          ) {
            endPosition++;
          } else {
            break;
          }
        }
      }
      currentNumber = this.inputText.slice(startPosition, endPosition);
    }
    if (!currentNumber.includes(this.decimalSeparatorSymbol)) {
      this.updateDisplay(this.decimalSeparatorSymbol);
    }
  }

  addButton(): void {
    this.addSymbol('+');
  }

  subtractButton(): void {
    this.addSymbol('-');
  }

  divideButton(): void {
    this.addSymbol('÷');
  }

  multiplyButton(): void {
    this.addSymbol('×');
  }

  exponentButton(): void {
    this.addSymbol('^');
  }

  factorialButton(): void {
    this.addSymbol('!');
  }

  percentButton(): void {
    this.addSymbol('%');
  }

  addSymbol(currentSymbol: string): void {
    const textLength = this.inputText.length;
    if (textLength > 0) {
      const pos = Math.min(Math.max(this.cursorPosition, 0), textLength);
      const nextChar = textLength - pos > 0 ? this.inputText[pos] : '0';
      const previousChar = pos > 0 ? this.inputText[pos - 1] : '0';
      const prevSymbol = pos > 1 ? this.inputText[pos - 2] : '0';

      const isValidInsertion =
        currentSymbol !== previousChar &&
        currentSymbol !== nextChar &&
        previousChar !== '√' &&
        previousChar !== this.decimalSeparatorSymbol &&
        (previousChar !== '(' || currentSymbol === '-') &&
        (!'+-÷×'.includes(prevSymbol) || !'+-÷×'.includes(previousChar));

      if (isValidInsertion) {
        if ('+-÷×^'.includes(previousChar)) {
          this.triggerHapticIfEnabled();
          const leftString = this.inputText.slice(0, pos - 1);
          const rightString = this.inputText.slice(pos, textLength);
          if (currentSymbol === '-') {
            if ('+-'.includes(previousChar)) {
              this.inputText = leftString + currentSymbol + rightString;
              this.cursorPosition = pos;
            } else {
              this.inputText = leftString + previousChar + currentSymbol + rightString;
              this.cursorPosition = pos + 1;
            }
          } else if (pos > 1 && this.inputText[pos - 2] !== '(') {
            this.inputText = leftString + currentSymbol + rightString;
            this.cursorPosition = pos;
          }
          this.updateInputDisplay();
          this.updateResultDisplay();
        } else if ('+-÷×^%!'.includes(nextChar) && currentSymbol !== '%') {
          this.triggerHapticIfEnabled();
          const leftString = this.inputText.slice(0, pos);
          const rightString = this.inputText.slice(pos + 1, textLength);
          if (pos > 0 && previousChar !== '(') {
            this.inputText = leftString + currentSymbol + rightString;
            this.cursorPosition = pos + 1;
          } else if (currentSymbol === '+') {
            this.inputText = leftString + rightString;
            this.cursorPosition = pos;
          }
          this.updateInputDisplay();
          this.updateResultDisplay();
        } else if (pos > 0 || (nextChar !== '0' && currentSymbol === '-')) {
          this.updateDisplay(currentSymbol);
        } else {
          this.triggerHapticIfEnabled();
        }
      } else {
        this.triggerHapticIfEnabled();
      }
    } else if (currentSymbol === '-') {
      this.updateDisplay(currentSymbol);
    } else {
      this.triggerHapticIfEnabled();
    }
  }

  sineButton(): void {
    this.updateDisplay(this.isInvActive ? 'sin⁻¹(' : 'sin(');
  }

  cosineButton(): void {
    this.updateDisplay(this.isInvActive ? 'cos⁻¹(' : 'cos(');
  }

  tangentButton(): void {
    this.updateDisplay(this.isInvActive ? 'tan⁻¹(' : 'tan(');
  }

  eButton(): void {
    this.updateDisplay('e');
  }

  naturalLogarithmButton(): void {
    this.updateDisplay(this.isInvActive ? 'exp(' : 'ln(');
  }

  logarithmButton(): void {
    this.updateDisplay(this.isInvActive ? '10^' : 'log(');
  }

  log2Button(): void {
    this.updateDisplay(this.isInvActive ? '2^' : 'log₂(');
  }

  piButton(): void {
    this.updateDisplay('π');
  }

  squareButton(): void {
    if (!this.isInvActive) {
      this.updateDisplay('√');
    } else {
      this.updateDisplay(this.preferences.addModuloButton ? '#' : '^2');
    }
  }

  degreeButton(): void {
    this.triggerHapticIfEnabled();
    this.isDegreeModeActivated = !this.isDegreeModeActivated;
    this.updateResultDisplay();
  }

  invButton(): void {
    this.triggerHapticIfEnabled();
    this.isInvActive = !this.isInvActive;
  }

  scientistModeSwitchButton(): void {
    this.triggerHapticIfEnabled();
    this.toggleScientificModeDrawer();
  }

  toggleScientificModeDrawer(): void {
    if (this.preferences.scientificMode === ScientificModeType.Off) return;
    this.isScientificModeExpanded = !this.isScientificModeExpanded;
  }

  leftParenthesisButton(): void {
    this.updateDisplay('(');
  }

  rightParenthesisButton(): void {
    this.updateDisplay(')');
  }

  parenthesesButton(): void {
    const pos = Math.min(Math.max(this.cursorPosition, 0), this.inputText.length);
    const textLength = this.inputText.length;
    let open = 0;
    let close = 0;
    for (let i = 0; i < pos; i++) {
      if (this.inputText[i] === '(') open++;
      if (this.inputText[i] === ')') close++;
    }
    const nextCharIsOp = textLength > pos && '×÷+-^'.includes(this.inputText[pos]);
    const prevChar = pos > 0 ? this.inputText[pos - 1] : '(';
    const shouldOpen =
      !nextCharIsOp && (open === close || prevChar === '(' || '×÷+-^'.includes(prevChar));
    this.updateDisplay(shouldOpen ? '(' : ')');
  }

  clearButton(): void {
    this.triggerHapticIfEnabled();
    this.inputText = '';
    this.cursorPosition = 0;
    this.resultText = '';
    this.isError = false;
    this.isStillSameCalculationAutoSave = false;
    this.isEqualLastAction = false;
  }

  backspaceButton(): void {
    this.triggerHapticIfEnabled();
    let pos = Math.min(Math.max(this.cursorPosition, 0), this.inputText.length);
    const textLength = this.inputText.length;
    if (this.isEqualLastAction) pos = textLength;
    if (pos === 0 || textLength === 0) return;

    let newValue = '';
    let isFunction = false;
    let isDecimal = false;
    let functionLength = 0;

    const functionsList = [
      'cos⁻¹(',
      'sin⁻¹(',
      'tan⁻¹(',
      'cos(',
      'sin(',
      'tan(',
      'ln(',
      'log(',
      'log₂(',
      'exp(',
    ];
    const leftPart = this.inputText.slice(0, pos);
    for (const fn of functionsList) {
      if (leftPart.endsWith(fn)) {
        newValue = this.inputText.slice(0, pos - fn.length) + this.inputText.slice(pos, textLength);
        isFunction = true;
        functionLength = fn.length - 1;
        break;
      }
    }

    if (!isFunction) {
      const leftNoSep = this.groupingSeparatorSymbol
        ? leftPart.split(this.groupingSeparatorSymbol).join('')
        : leftPart;
      functionLength = leftPart.length - leftNoSep.length;
      const truncatedLeft = leftNoSep.slice(0, -1);
      const rightPart = this.inputText.slice(pos, textLength);
      newValue = truncatedLeft + rightPart;
      isDecimal = this.inputText[pos - 1] === this.decimalSeparatorSymbol;
    }

    let rightSideCommas = 0;
    if (isDecimal) {
      const oldString = this.inputText;
      let immediateRightDigits = 0;
      let idx = pos;
      while (idx < textLength && /\d/.test(oldString[idx])) {
        idx++;
        immediateRightDigits++;
      }
      if (immediateRightDigits > 3) rightSideCommas = Math.floor(immediateRightDigits / 3);
    }

    const newFormatted = NumberFormatter.format(
      newValue,
      this.decimalSeparatorSymbol,
      this.groupingSeparatorSymbol,
      this.numberingSystem,
    );
    let cursorOffset = newFormatted.length - newValue.length - rightSideCommas;
    if (cursorOffset < 0) cursorOffset = 0;
    this.inputText = newFormatted;
    const computed = pos - 1 + cursorOffset - functionLength;
    this.cursorPosition = Math.max(0, Math.min(Math.max(computed, 0), newFormatted.length));
    this.isEqualLastAction = false;
    this.updateResultDisplay();
  }

  private roundResult(result: BigDecimal): BigDecimal {
    const precision = this.preferences.numberPrecision;
    let newResult = result.withScale(precision, 'halfEven');
    if (
      this.preferences.scientificNotation &&
      (newResult.compareTo(BigDecimal.from(9999)) >= 0 ||
        newResult.compareTo(BigDecimal.from(0.1)) <= 0)
    ) {
      newResult = BigDecimal.from(result.doubleValue.toPrecision(4));
    }
    const temp = newResult.toString().split('E-').join('').split('E').join('');
    const allZero = [...temp].every((c) => c === '0');
    if (allZero || newResult.toString().startsWith('0E')) return BigDecimal.zero;
    return newResult;
  }

  updateResultDisplay(): void {
    this.isError = false;
    const calc = this.inputText;
    if (!calc) {
      this.resultText = '';
      return;
    }
    const state = createErrorState();
    const cleaned = this.expression.getCleanExpression(
      calc,
      this.decimalSeparatorSymbol,
      this.groupingSeparatorSymbol,
      state,
    );
    const calcInstance = new Calculator(this.preferences.numberPrecision);
    const rawResult = calcInstance.evaluate(cleaned, this.isDegreeModeActivated, state);
    this.lastState = state;
    this.calculationResult = rawResult;

    if (!hasErrorState(state)) {
      this.calculationResult = this.roundResult(rawResult);
      const formatted = this.formatResultString(this.calculationResult);
      this.resultText = formatted !== calc ? formatted : '';
      if (this.preferences.autoSaveWithoutEqual && calc !== formatted) {
        this.autoSaveHistoryEntry(calc, formatted);
      }
    } else if (
      state.isInfinity &&
      !state.divisionByZero &&
      !state.domainError &&
      !state.requireRealNumber
    ) {
      this.resultText = state.lastResultNegative ? '-Infinity' : 'Value too large';
    } else {
      this.resultText = '';
    }
  }

  private formatResultString(value: BigDecimal): string {
    const resultString = value.toString();
    let formatted = NumberFormatter.format(
      resultString.replace('.', this.decimalSeparatorSymbol),
      this.decimalSeparatorSymbol,
      this.groupingSeparatorSymbol,
      this.numberingSystem,
    );
    if (
      !this.preferences.scientificNotation ||
      !(
        value.compareTo(BigDecimal.from(9999)) >= 0 ||
        value.compareTo(BigDecimal.from(0.1)) <= 0
      )
    ) {
      const parts = resultString.split('.');
      if (parts.length > 1) {
        const after = parts[1].replace(/0+$/, '');
        const withoutZeros = after ? `${parts[0]}.${after}` : parts[0];
        formatted = NumberFormatter.format(
          withoutZeros.replace('.', this.decimalSeparatorSymbol),
          this.decimalSeparatorSymbol,
          this.groupingSeparatorSymbol,
          this.numberingSystem,
        );
      }
    }
    return formatted;
  }

  private nowMillis(): number {
    return this.callbacks.nowMillis ? this.callbacks.nowMillis() : Date.now();
  }

  private autoSaveHistoryEntry(calculation: string, formattedResult: string): void {
    const list = this.historyStore.load();
    if (this.isStillSameCalculationAutoSave) {
      const idx = list.findIndex((h) => h.id === this.lastHistoryElementId);
      if (idx >= 0) {
        list[idx] = {
          ...list[idx],
          calculation,
          result: formattedResult,
          time: String(this.nowMillis()),
        };
        this.history = this.historyStore.save(list, this.historySize);
        return;
      }
    }
    const item = makeHistoryItem(calculation, formattedResult, String(this.nowMillis()), generateId());
    list.push(item);
    this.lastHistoryElementId = item.id;
    this.isStillSameCalculationAutoSave = true;
    this.history = this.historyStore.save(list, this.historySize);
  }

  equalsButton(): void {
    this.triggerHapticIfEnabled();
    const calc = this.inputText;
    if (!calc) {
      this.resultText = '';
      return;
    }
    const state = createErrorState();
    const cleaned = this.expression.getCleanExpression(
      calc,
      this.decimalSeparatorSymbol,
      this.groupingSeparatorSymbol,
      state,
    );
    const calcInstance = new Calculator(this.preferences.numberPrecision);
    const rawResult = calcInstance.evaluate(cleaned, this.isDegreeModeActivated, state);
    this.lastState = state;

    if (!hasErrorState(state)) {
      this.calculationResult = this.roundResult(rawResult);
      const formatted = this.formatResultString(this.calculationResult);
      this.inputText = formatted;
      this.cursorPosition = this.inputText.length;
      this.resultText = '';
      this.isError = false;
      if (calc !== formatted) {
        const list = this.historyStore.load();
        this.isStillSameCalculationAutoSave = false;
        const last = list[list.length - 1];
        if (!last || last.calculation !== calc) {
          const item = makeHistoryItem(
            calc,
            formatted,
            String(this.nowMillis()),
            generateId(),
          );
          list.push(item);
          this.history = this.historyStore.save(list, this.historySize);
          this.lastHistoryElementId = item.id;
        }
      }
      this.isEqualLastAction = true;
    } else {
      this.isError = true;
      const msg = primaryErrorMessage(state);
      if (msg) {
        this.resultText = msg;
      } else {
        this.resultText = this.formatResultString(this.calculationResult);
        this.isEqualLastAction = true;
      }
    }
  }

  saveAndReloadPreferences(): void {
    this.preferencesRepo.save(this.preferences);
    this.reloadFromPreferences();
  }

  reloadFromPreferences(): void {
    this.isDegreeModeActivated = !this.preferences.useRadiansByDefault;
    this.updateInputDisplay();
    this.updateResultDisplay();
    this.trimHistoryToLimit();
    this.isScientificModeExpanded = this.preferences.scientificMode === ScientificModeType.Active;
  }

  insertHistoryValue(rawValue: string): void {
    const wrapped =
      rawValue.length === 0
        ? '()'
        : rawValue.startsWith('(') && rawValue.endsWith(')')
          ? rawValue
          : `(${rawValue})`;
    this.updateDisplay(wrapped);
  }

  restoreCalculationFromHistory(item: HistoryItem): void {
    this.insertHistoryValue(item.calculation);
  }

  restoreResultFromHistory(item: HistoryItem): void {
    this.insertHistoryValue(item.result);
  }

  deleteHistoryItem(id: string): void {
    if (!this.preferences.deleteHistoryOnSwipe) return;
    const idx = this.history.findIndex((h) => h.id === id);
    if (idx < 0) return;
    const current = this.history.slice();
    if (current[idx].time && idx + 1 < current.length && !current[idx + 1].time) {
      current[idx + 1] = { ...current[idx + 1], time: current[idx].time };
    }
    current.splice(idx, 1);
    this.history = this.historyStore.save(current, this.historySize);
  }

  clearHistory(): void {
    this.historyStore.clear();
    this.history = [];
  }

  trimHistoryToLimit(): HistoryItem[] {
    const maxSize = this.historySize;
    const list = this.historyStore.load();
    if (maxSize >= 0 && list.length > maxSize) {
      const trimmed = list.slice(list.length - maxSize);
      this.history = this.historyStore.save(trimmed, maxSize);
      return this.history;
    }
    this.history = list;
    return list;
  }

  getHistorySizeOptions(): HistorySizeOption[] {
    return HISTORY_SIZE_OPTIONS;
  }

  static createWithDefaults(
    storage: KeyValueStore,
    callbacks: CalculatorUiCallbacks = {},
  ): CalculatorViewModel {
    const repo = new PreferencesRepository(storage as Storage);
    const vm = new CalculatorViewModel(storage as Storage, repo, callbacks);
    vm.preferences = { ...DEFAULT_PREFERENCES };
    return vm;
  }
}
