// SPDX-License-Identifier: GPL-3.0-only
// themes.ts - Themes, palettes, and day/night overrides ported from OpenCalcCore/Themes.swift

export interface ThemePalette {
  foreground: string;
  background: string;
  popupBackground: string;
  historyBackground: string;
  textPrimary: string;
  textSecondary: string;
  textTertiary: string;
  textCategory: string;
  buttonDefault: string;
  buttonSymbol: string;
  buttonClear: string;
  buttonEquals: string;
  buttonRipple: string;
  separator: string;
  errorColor: string;
  switchPrimary: string;
  switchOnPrimary: string;
  switchSurfaceVariant: string;
}

export enum AppThemeIndex {
  Default = 0,
  Amoled = 1,
  MaterialYou = 2,
}

export enum DayNightMode {
  Unspecified = -2,
  FollowSystem = -1,
  Light = 1,
  Dark = 2,
}

export enum ThemeStyleOption {
  System = 0,
  Light = 1,
  Dark = 2,
  Amoled = 3,
}

export const PALETTE_LIGHT: ThemePalette = {
  foreground: '#EFEFEF',
  background: '#FFFFFF',
  popupBackground: '#FFFFFF',
  historyBackground: '#FFFFFF',
  textPrimary: '#000000',
  textSecondary: '#595959',
  textTertiary: '#7E7E7E',
  textCategory: '#595959',
  buttonDefault: '#EFEFEF',
  buttonSymbol: '#B4D2E4',
  buttonClear: '#B7DABD',
  buttonEquals: '#DCB5C5',
  buttonRipple: '#C3C3C3',
  separator: '#FFFFFF',
  errorColor: '#F44B3F',
  switchPrimary: '#B4D2E4',
  switchOnPrimary: '#FFFFFF',
  switchSurfaceVariant: '#636363',
};

export const PALETTE_DARK: ThemePalette = {
  foreground: '#535353',
  background: '#121212',
  popupBackground: '#323232',
  historyBackground: '#404040',
  textPrimary: '#EFEFEF',
  textSecondary: '#BDBDBD',
  textTertiary: '#B1B1B1',
  textCategory: '#B1B1B1',
  buttonDefault: '#333333',
  buttonSymbol: '#0070BC',
  buttonClear: '#00BA20',
  buttonEquals: '#B3004D',
  buttonRipple: '#9E9E9E',
  separator: '#121212',
  errorColor: '#F44B3F',
  switchPrimary: '#0070BC',
  switchOnPrimary: '#393939',
  switchSurfaceVariant: '#636363',
};

export const PALETTE_AMOLED: ThemePalette = {
  foreground: '#000000',
  background: '#000000',
  popupBackground: '#323232',
  historyBackground: '#000000',
  textPrimary: '#EFEFEF',
  textSecondary: '#BDBDBD',
  textTertiary: '#B1B1B1',
  textCategory: '#BDBDBD',
  buttonDefault: '#000000',
  buttonSymbol: '#1A1A1A',
  buttonClear: '#111111',
  buttonEquals: '#1E1E1E',
  buttonRipple: '#9E9E9E',
  separator: '#EFEFEF',
  errorColor: '#F44B3F',
  switchPrimary: '#FFFFFF',
  switchOnPrimary: '#D3D3D3',
  switchSurfaceVariant: '#636363',
};

export const PALETTE_M3_LIGHT: ThemePalette = {
  foreground: '#D3E4FF',
  background: '#FFFFFF',
  popupBackground: '#E6F0FF',
  historyBackground: '#E6F0FF',
  textPrimary: '#1A1C1E',
  textSecondary: '#43474E',
  textTertiary: '#73777F',
  textCategory: '#3B608F',
  buttonDefault: '#F1F3F4',
  buttonSymbol: '#D3E4FF',
  buttonClear: '#BFEFE0',
  buttonEquals: '#DCE1FF',
  buttonRipple: '#C3C7CF',
  separator: '#FFFFFF',
  errorColor: '#F44B3F',
  switchPrimary: '#4F6FFF',
  switchOnPrimary: '#FFFFFF',
  switchSurfaceVariant: '#636363',
};

export const PALETTE_M3_DARK: ThemePalette = {
  foreground: '#2B3B54',
  background: '#111418',
  popupBackground: '#2C323A',
  historyBackground: '#232930',
  textPrimary: '#E2E2E6',
  textSecondary: '#C4C6CF',
  textTertiary: '#9CA3AE',
  textCategory: '#9DB7E8',
  buttonDefault: '#282D33',
  buttonSymbol: '#35557F',
  buttonClear: '#1C6B58',
  buttonEquals: '#4A518A',
  buttonRipple: '#9E9E9E',
  separator: '#111418',
  errorColor: '#F44B3F',
  switchPrimary: '#8EAEFF',
  switchOnPrimary: '#1A1C1E',
  switchSurfaceVariant: '#636363',
};

export function resolveColorScheme(
  theme: AppThemeIndex,
  forceDayNight: DayNightMode,
  systemDark: boolean,
): 'light' | 'dark' {
  if (theme === AppThemeIndex.Amoled) return 'dark';
  if (forceDayNight === DayNightMode.Light) return 'light';
  if (forceDayNight === DayNightMode.Dark) return 'dark';
  return systemDark ? 'dark' : 'light';
}

export function resolvePalette(
  theme: AppThemeIndex,
  forceDayNight: DayNightMode,
  systemDark: boolean,
): ThemePalette {
  const resolved = resolveColorScheme(theme, forceDayNight, systemDark);
  if (theme === AppThemeIndex.Amoled) return PALETTE_AMOLED;
  if (theme === AppThemeIndex.MaterialYou) {
    return resolved === 'dark' ? PALETTE_M3_DARK : PALETTE_M3_LIGHT;
  }
  return resolved === 'dark' ? PALETTE_DARK : PALETTE_LIGHT;
}
