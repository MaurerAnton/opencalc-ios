// SPDX-License-Identifier: GPL-3.0-only
// Themes.swift - Themes, palettes, and day/night overrides ported from OpenCalc

import SwiftUI

public struct ThemePalette: Equatable, Sendable {
    public let foreground: Color
    public let background: Color
    public let popupBackground: Color
    public let historyBackground: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let textTertiary: Color
    public let textCategory: Color
    public let buttonDefault: Color
    public let buttonSymbol: Color
    public let buttonClear: Color
    public let buttonEquals: Color
    public let buttonRipple: Color
    public let separator: Color
    public let errorColor: Color
    public let switchPrimary: Color
    public let switchOnPrimary: Color
    public let switchSurfaceVariant: Color

    public static let light = ThemePalette(
        foreground: Color(hex: 0xEFEFEF),
        background: Color(hex: 0xFFFFFF),
        popupBackground: Color(hex: 0xFFFFFF),
        historyBackground: Color(hex: 0xFFFFFF),
        textPrimary: Color(hex: 0x000000),
        textSecondary: Color(hex: 0x595959),
        textTertiary: Color(hex: 0x7E7E7E),
        textCategory: Color(hex: 0x595959),
        buttonDefault: Color(hex: 0xEFEFEF),
        buttonSymbol: Color(hex: 0xB4D2E4),
        buttonClear: Color(hex: 0xB7DABD),
        buttonEquals: Color(hex: 0xDCB5C5),
        buttonRipple: Color(hex: 0xC3C3C3),
        separator: Color(hex: 0xFFFFFF),
        errorColor: Color(hex: 0xF44B3F),
        switchPrimary: Color(hex: 0xB4D2E4),
        switchOnPrimary: Color(hex: 0xFFFFFF),
        switchSurfaceVariant: Color(hex: 0x636363)
    )

    public static let dark = ThemePalette(
        foreground: Color(hex: 0x535353),
        background: Color(hex: 0x121212),
        popupBackground: Color(hex: 0x323232),
        historyBackground: Color(hex: 0x404040),
        textPrimary: Color(hex: 0xEFEFEF),
        textSecondary: Color(hex: 0xBDBDBD),
        textTertiary: Color(hex: 0xB1B1B1),
        textCategory: Color(hex: 0xB1B1B1),
        buttonDefault: Color(hex: 0x333333),
        buttonSymbol: Color(hex: 0x0070BC),
        buttonClear: Color(hex: 0x00BA20),
        buttonEquals: Color(hex: 0xB3004D),
        buttonRipple: Color(hex: 0x9E9E9E),
        separator: Color(hex: 0x121212),
        errorColor: Color(hex: 0xF44B3F),
        switchPrimary: Color(hex: 0x0070BC),
        switchOnPrimary: Color(hex: 0x393939),
        switchSurfaceVariant: Color(hex: 0x636363)
    )

    public static let amoled = ThemePalette(
        foreground: Color(hex: 0x000000),
        background: Color(hex: 0x000000),
        popupBackground: Color(hex: 0x323232),
        historyBackground: Color(hex: 0x000000),
        textPrimary: Color(hex: 0xEFEFEF),
        textSecondary: Color(hex: 0xBDBDBD),
        textTertiary: Color(hex: 0xB1B1B1),
        textCategory: Color(hex: 0xBDBDBD),
        buttonDefault: Color(hex: 0x000000),
        buttonSymbol: Color(hex: 0x1A1A1A),
        buttonClear: Color(hex: 0x111111),
        buttonEquals: Color(hex: 0x1E1E1E),
        buttonRipple: Color(hex: 0x9E9E9E),
        separator: Color(hex: 0xEFEFEF),
        errorColor: Color(hex: 0xF44B3F),
        switchPrimary: Color(hex: 0xFFFFFF),
        switchOnPrimary: Color(hex: 0xD3D3D3),
        switchSurfaceVariant: Color(hex: 0x636363)
    )

    public static let materialYouLight = ThemePalette(
        foreground: Color(hex: 0xD3E4FF),
        background: Color(hex: 0xFFFFFF),
        popupBackground: Color(hex: 0xE6F0FF),
        historyBackground: Color(hex: 0xE6F0FF),
        textPrimary: Color(hex: 0x1A1C1E),
        textSecondary: Color(hex: 0x43474E),
        textTertiary: Color(hex: 0x73777F),
        textCategory: Color(hex: 0x3B608F),
        buttonDefault: Color(hex: 0xF1F3F4),
        buttonSymbol: Color(hex: 0xD3E4FF),
        buttonClear: Color(hex: 0xBFEFE0),
        buttonEquals: Color(hex: 0xDCE1FF),
        buttonRipple: Color(hex: 0xC3C7CF),
        separator: Color(hex: 0xFFFFFF),
        errorColor: Color(hex: 0xF44B3F),
        switchPrimary: Color(hex: 0x4F6FFF),
        switchOnPrimary: Color(hex: 0xFFFFFF),
        switchSurfaceVariant: Color(hex: 0x636363)
    )

    public static let materialYouDark = ThemePalette(
        foreground: Color(hex: 0x2B3B54),
        background: Color(hex: 0x111418),
        popupBackground: Color(hex: 0x2C323A),
        historyBackground: Color(hex: 0x232930),
        textPrimary: Color(hex: 0xE2E2E6),
        textSecondary: Color(hex: 0xC4C6CF),
        textTertiary: Color(hex: 0x9CA3AE),
        textCategory: Color(hex: 0x9DB7E8),
        buttonDefault: Color(hex: 0x282D33),
        buttonSymbol: Color(hex: 0x35557F),
        buttonClear: Color(hex: 0x1C6B58),
        buttonEquals: Color(hex: 0x4A518A),
        buttonRipple: Color(hex: 0x9E9E9E),
        separator: Color(hex: 0x111418),
        errorColor: Color(hex: 0xF44B3F),
        switchPrimary: Color(hex: 0x8EAEFF),
        switchOnPrimary: Color(hex: 0x1A1C1E),
        switchSurfaceVariant: Color(hex: 0x636363)
    )
}

public extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

public struct ThemeResolver: Sendable {

    public static func resolvedColorScheme(
        preferences: AppPreferences,
        systemScheme: ColorScheme
    ) -> ColorScheme {
        let theme = preferences.theme
        if theme == AppThemeIndex.amoledTheme {
            return .dark
        }
        switch preferences.forceDayNight {
        case DayNightMode.light.rawValue:
            return .light
        case DayNightMode.dark.rawValue:
            return .dark
        default:
            return systemScheme
        }
    }

    public static func palette(
        preferences: AppPreferences,
        systemScheme: ColorScheme
    ) -> ThemePalette {
        let resolved = resolvedColorScheme(preferences: preferences, systemScheme: systemScheme)
        let theme = preferences.theme
        if theme == AppThemeIndex.amoledTheme {
            return .amoled
        }
        if theme == AppThemeIndex.materialYouTheme {
            return resolved == .dark ? .materialYouDark : .materialYouLight
        }
        return resolved == .dark ? .dark : .light
    }

    public static func themeNameFromPreferences(_ preferences: AppPreferences) -> String {
        switch preferences.theme {
        case AppThemeIndex.defaultTheme:
            return preferences.forceDayNight == DayNightMode.dark.rawValue ? "Dark" : "Light"
        case AppThemeIndex.materialYouTheme:
            return "System (Material You)"
        case AppThemeIndex.amoledTheme:
            return "Amoled"
        default:
            return "Light"
        }
    }

    public static func selectedStyleOption(for preferences: AppPreferences) -> ThemeStyleOption {
        switch preferences.theme {
        case AppThemeIndex.amoledTheme:
            return .amoled
        case AppThemeIndex.materialYouTheme:
            return .system
        default:
            switch preferences.forceDayNight {
            case DayNightMode.light.rawValue:
                return .light
            case DayNightMode.dark.rawValue:
                return .dark
            default:
                return .system
            }
        }
    }

    public static func apply(style: ThemeStyleOption, to preferences: AppPreferences) {
        switch style {
        case .system:
            preferences.theme = AppThemeIndex.materialYouTheme
            preferences.forceDayNight = DayNightMode.followSystem.rawValue
        case .light:
            preferences.theme = AppThemeIndex.defaultTheme
            preferences.forceDayNight = DayNightMode.light.rawValue
        case .dark:
            preferences.theme = AppThemeIndex.defaultTheme
            preferences.forceDayNight = DayNightMode.dark.rawValue
        case .amoled:
            preferences.theme = AppThemeIndex.amoledTheme
            preferences.forceDayNight = DayNightMode.dark.rawValue
        }
    }
}
