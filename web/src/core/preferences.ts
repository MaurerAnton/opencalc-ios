// SPDX-License-Identifier: GPL-3.0-only
// preferences.ts - App preferences, keys, scientific mode, and migrator ported from OpenCalcCore/Preferences.swift

import { AppThemeIndex, DayNightMode, ThemeStyleOption } from './themes';
import { NumberingSystem } from './numberFormatter';

export const PreferencesKeys = {
  theme: 'darkempire78.opencalculator.THEME',
  forceDayNight: 'darkempire78.opencalculator.FORCE_DAY_NIGHT',
  vibrationMode: 'darkempire78.opencalculator.KEY_VIBRATION_STATUS',
  history: 'darkempire78.opencalculator.HISTORY_ELEMENTS',
  preventPhoneFromSleeping: 'darkempire78.opencalculator.PREVENT_PHONE_FROM_SLEEPING',
  historySize: 'darkempire78.opencalculator.HISTORY_SIZE',
  scientificMode: 'darkempire78.opencalculator.SCIENTIFIC_MODE_ENABLED_BY_DEFAULT',
  useRadiansByDefault: 'darkempire78.opencalculator.RADIANS_INSTEAD_OF_DEGREES_BY_DEFAULT',
  numberPrecision: 'darkempire78.opencalculator.NUMBER_PRECISION',
  scientificNotation: 'darkempire78.opencalculator.WRITE_NUMBER_INTO_SCIENTIC_NOTATION',
  longClickToCopyValue: 'darkempire78.opencalculator.LONG_CLICK_TO_COPY_VALUE',
  addModuloButton: 'darkempire78.opencalculator.ADD_MODULO_BUTTON',
  splitParenthesisButton: 'darkempire78.opencalculator.SPLIT_PARENTHESIS_BUTTON',
  deleteHistoryOnSwipe: 'darkempire78.opencalculator.DELETE_HISTORY_ELEMENT_ON_SWIPE',
  autoSaveWithoutEqual: 'darkempire78.opencalculator.AUTO_SAVE_CALCULATION_WITHOUT_EQUAL_BUTTON',
  moveBackButtonLeft: 'darkempire78.opencalculator.MOVE_BACK_BUTTON_LEFT',
  numberingSystem: 'darkempire78.opencalculator.NUMBERING_SYSTEM',
  showOnLockScreen: 'darkempire78.opencalculator.KEY_SHOW_ON_LOCK_SCREEN',
} as const;

export enum ScientificModeType {
  NotActive = 0,
  Active = 1,
  Off = 2,
}

export interface HistorySizeOption {
  value: number;
  label: string;
}

export const HISTORY_SIZE_OPTIONS: HistorySizeOption[] = [
  { value: 0, label: '0' },
  { value: 10, label: '10' },
  { value: 20, label: '20' },
  { value: 50, label: '50' },
  { value: 100, label: '100' },
  { value: 200, label: '200' },
  { value: 500, label: '500' },
  { value: 1000, label: '1000' },
  { value: -1, label: '∞' },
];

export interface AppPreferences {
  theme: AppThemeIndex;
  forceDayNight: DayNightMode;
  vibrationMode: boolean;
  preventPhoneFromSleeping: boolean;
  historySize: number;
  scientificMode: ScientificModeType;
  useRadiansByDefault: boolean;
  numberPrecision: number;
  scientificNotation: boolean;
  longClickToCopyValue: boolean;
  addModuloButton: boolean;
  splitParenthesisButton: boolean;
  deleteHistoryOnSwipe: boolean;
  autoSaveWithoutEqual: boolean;
  moveBackButtonLeft: boolean;
  numberingSystem: NumberingSystem;
  showOnLockScreen: boolean;
}

export const DEFAULT_PREFERENCES: AppPreferences = {
  theme: AppThemeIndex.Default,
  forceDayNight: DayNightMode.FollowSystem,
  vibrationMode: false,
  preventPhoneFromSleeping: false,
  historySize: 50,
  scientificMode: ScientificModeType.Off,
  useRadiansByDefault: false,
  numberPrecision: 10,
  scientificNotation: false,
  longClickToCopyValue: true,
  addModuloButton: false,
  splitParenthesisButton: false,
  deleteHistoryOnSwipe: true,
  autoSaveWithoutEqual: false,
  moveBackButtonLeft: false,
  numberingSystem: NumberingSystem.International,
  showOnLockScreen: false,
};

export class PreferencesRepository {
  private readonly storage: Storage;

  constructor(storage: Storage = window.localStorage) {
    this.storage = storage;
  }

  load(): AppPreferences {
    const getBool = (k: string, def: boolean): boolean => {
      const v = this.storage.getItem(k);
      if (v === null) return def;
      return v === 'true';
    };
    const getInt = (k: string, def: number): number => {
      const v = this.storage.getItem(k);
      if (v === null) return def;
      const n = Number.parseInt(v, 10);
      return Number.isFinite(n) ? n : def;
    };
    const themeRaw = getInt(PreferencesKeys.theme, DEFAULT_PREFERENCES.theme);
    const dayNightRaw = getInt(PreferencesKeys.forceDayNight, DEFAULT_PREFERENCES.forceDayNight);
    const sciRaw = getInt(PreferencesKeys.scientificMode, DEFAULT_PREFERENCES.scientificMode);
    const numSysRaw = getInt(PreferencesKeys.numberingSystem, DEFAULT_PREFERENCES.numberingSystem);
    const precision = Math.max(0, Math.min(100, getInt(PreferencesKeys.numberPrecision, DEFAULT_PREFERENCES.numberPrecision)));
    return {
      theme:
        themeRaw === AppThemeIndex.Amoled
          ? AppThemeIndex.Amoled
          : themeRaw === AppThemeIndex.MaterialYou
            ? AppThemeIndex.MaterialYou
            : AppThemeIndex.Default,
      forceDayNight:
        dayNightRaw === DayNightMode.Dark
          ? DayNightMode.Dark
          : dayNightRaw === DayNightMode.Light
            ? DayNightMode.Light
            : DayNightMode.FollowSystem,
      vibrationMode: getBool(PreferencesKeys.vibrationMode, DEFAULT_PREFERENCES.vibrationMode),
      preventPhoneFromSleeping: getBool(
        PreferencesKeys.preventPhoneFromSleeping,
        DEFAULT_PREFERENCES.preventPhoneFromSleeping,
      ),
      historySize: getInt(PreferencesKeys.historySize, DEFAULT_PREFERENCES.historySize),
      scientificMode: (sciRaw as ScientificModeType) ?? ScientificModeType.Off,
      useRadiansByDefault: getBool(
        PreferencesKeys.useRadiansByDefault,
        DEFAULT_PREFERENCES.useRadiansByDefault,
      ),
      numberPrecision: precision,
      scientificNotation: getBool(
        PreferencesKeys.scientificNotation,
        DEFAULT_PREFERENCES.scientificNotation,
      ),
      longClickToCopyValue: getBool(
        PreferencesKeys.longClickToCopyValue,
        DEFAULT_PREFERENCES.longClickToCopyValue,
      ),
      addModuloButton: getBool(PreferencesKeys.addModuloButton, DEFAULT_PREFERENCES.addModuloButton),
      splitParenthesisButton: getBool(
        PreferencesKeys.splitParenthesisButton,
        DEFAULT_PREFERENCES.splitParenthesisButton,
      ),
      deleteHistoryOnSwipe: getBool(
        PreferencesKeys.deleteHistoryOnSwipe,
        DEFAULT_PREFERENCES.deleteHistoryOnSwipe,
      ),
      autoSaveWithoutEqual: getBool(
        PreferencesKeys.autoSaveWithoutEqual,
        DEFAULT_PREFERENCES.autoSaveWithoutEqual,
      ),
      moveBackButtonLeft: getBool(
        PreferencesKeys.moveBackButtonLeft,
        DEFAULT_PREFERENCES.moveBackButtonLeft,
      ),
      numberingSystem:
        numSysRaw === NumberingSystem.Indian
          ? NumberingSystem.Indian
          : NumberingSystem.International,
      showOnLockScreen: getBool(PreferencesKeys.showOnLockScreen, DEFAULT_PREFERENCES.showOnLockScreen),
    };
  }

  save(prefs: AppPreferences): void {
    this.storage.setItem(PreferencesKeys.theme, String(prefs.theme));
    this.storage.setItem(PreferencesKeys.forceDayNight, String(prefs.forceDayNight));
    this.storage.setItem(PreferencesKeys.vibrationMode, String(prefs.vibrationMode));
    this.storage.setItem(PreferencesKeys.preventPhoneFromSleeping, String(prefs.preventPhoneFromSleeping));
    this.storage.setItem(PreferencesKeys.historySize, String(prefs.historySize));
    this.storage.setItem(PreferencesKeys.scientificMode, String(prefs.scientificMode));
    this.storage.setItem(PreferencesKeys.useRadiansByDefault, String(prefs.useRadiansByDefault));
    this.storage.setItem(PreferencesKeys.numberPrecision, String(prefs.numberPrecision));
    this.storage.setItem(PreferencesKeys.scientificNotation, String(prefs.scientificNotation));
    this.storage.setItem(PreferencesKeys.longClickToCopyValue, String(prefs.longClickToCopyValue));
    this.storage.setItem(PreferencesKeys.addModuloButton, String(prefs.addModuloButton));
    this.storage.setItem(PreferencesKeys.splitParenthesisButton, String(prefs.splitParenthesisButton));
    this.storage.setItem(PreferencesKeys.deleteHistoryOnSwipe, String(prefs.deleteHistoryOnSwipe));
    this.storage.setItem(PreferencesKeys.autoSaveWithoutEqual, String(prefs.autoSaveWithoutEqual));
    this.storage.setItem(PreferencesKeys.moveBackButtonLeft, String(prefs.moveBackButtonLeft));
    this.storage.setItem(PreferencesKeys.numberingSystem, String(prefs.numberingSystem));
    this.storage.setItem(PreferencesKeys.showOnLockScreen, String(prefs.showOnLockScreen));
  }

  applyThemeStyle(prefs: AppPreferences, style: ThemeStyleOption): AppPreferences {
    switch (style) {
      case ThemeStyleOption.System:
        return { ...prefs, theme: AppThemeIndex.Default, forceDayNight: DayNightMode.FollowSystem };
      case ThemeStyleOption.Light:
        return { ...prefs, theme: AppThemeIndex.Default, forceDayNight: DayNightMode.Light };
      case ThemeStyleOption.Dark:
        return { ...prefs, theme: AppThemeIndex.Default, forceDayNight: DayNightMode.Dark };
      case ThemeStyleOption.Amoled:
        return { ...prefs, theme: AppThemeIndex.Amoled, forceDayNight: DayNightMode.Dark };
    }
  }

  selectedStyleOption(prefs: AppPreferences): ThemeStyleOption {
    if (prefs.theme === AppThemeIndex.Amoled) return ThemeStyleOption.Amoled;
    if (prefs.theme === AppThemeIndex.MaterialYou) return ThemeStyleOption.System;
    if (prefs.forceDayNight === DayNightMode.Light) return ThemeStyleOption.Light;
    if (prefs.forceDayNight === DayNightMode.Dark) return ThemeStyleOption.Dark;
    return ThemeStyleOption.System;
  }
}
