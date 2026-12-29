<!-- SPDX-License-Identifier: GPL-3.0-only -->
# Parity Matrix: OpenCalc (Android) → OpenCalc iOS

Upstream repository: `https://github.com/clementwzk/OpenCalc` at commit `0584d61189e916a62a3b402223b35e1d7a3093db` (`0584d61`).
License: `GPL-3.0-only`.

## Core Mathematical Engine

| Upstream File | iOS Swift Counterpart | Status | Notes |
|---|---|---|---|
| `calculator/Calculator.kt` | `Sources/OpenCalcCore/Calculator.swift` | Complete | Recursive descent parser, `factorial`, Lanczos `gammaLanczos`, `exponentiation`, `bigDecimalSqrtFormerAndroidVersion`, `sin`/`cos`/`tan`/`arcsi`/`arcco`/`arcta`, `ln`/`logtwo`/`logten`/`xp`, modulo `#`, division edge case `-2.4492935982947064E-16`, floating-point cleanup |
| Java `BigDecimal` / `BigInteger` | `Sources/OpenCalcCore/BigDecimal.swift` | Complete | Arbitrary-precision decimal with scaled digit arrays, add/sub/mul/long-division with rounding modes (`halfDown`, `halfEven`, `halfUp`, `up`, `down`, `ceiling`, `floor`, `unnecessary`), `rem`, `pow`, `sqrt` Newton iteration, Java-compatible `description` (plain vs scientific `E`), `ulp` |
| `calculator/parser/Expression.kt` | `Sources/OpenCalcCore/Expression.swift` | Complete | `getCleanExpression`, `replaceSymbolsFromCalculation`, `getPercentString` (nested `%`, `!%`, `)%`, `+`/`-` percentage-base expansion), `addParenthesis`, `addMultiply` (implicit multiplication), `formatSquare`, `formatFactorial` |
| `calculator/parser/NumberFormatter.kt` | `Sources/OpenCalcCore/NumberFormatter.swift` | Complete | `format`, `extractString`, `addSeparators`, `formatIntegers`, `formatIndianNumberingSystem`, `NumberingSystem` enum (`INTERNATIONAL`, `INDIAN`) |
| `TextSizeAdjuster.kt` | `Sources/OpenCalcCore/TextSizeAdjuster.swift` | Complete | Orientation & screen-size bounds (`inputBounds`, `outputBounds`), dynamic width-based reduction |
| `util/ScientificMode.kt` | `Sources/OpenCalcCore/Preferences.swift` (`ScientificModeType`) | Complete | `NOT_ACTIVE` (0), `ACTIVE` (1), `OFF` (2) with exact descriptions |
| `util/MyPreferenceMigrator.kt` | `Sources/OpenCalcCore/Preferences.swift` (`ScientificModePreferenceMigrator`) | Complete | Boolean-to-ordinal migration, valid ordinal passthrough, invalid reset to `OFF` |

## State, Persistence & Themes

| Upstream File | iOS Swift Counterpart | Status | Notes |
|---|---|---|---|
| `MyPreferences.kt` | `Sources/OpenCalcCore/Preferences.swift` (`AppPreferences`, `PreferencesKeys`) | Complete | All 18 preference keys preserved with exact upstream key strings and defaults; history load/save/update/trim |
| `history/History.kt` | `Sources/OpenCalcCore/History.swift` (`HistoryItem`, `HistoryDateFormatter`, `HistoryStore`) | Complete | JSON serialization (`calculation`, `result`, `time`, `id`), relative time buckets, max-size trimming |
| `history/HistoryAdapter.kt` | `Sources/OpenCalcApp/HistoryPanelView.swift` | Complete | Date-grouped headers and separators, tap calculation/result to insert wrapped in parentheses, long-press copy, swipe-to-delete with next-item time inheritance |
| `Themes.kt` + `values/colors.xml` + `values-night/colors.xml` | `Sources/OpenCalcCore/Themes.swift`, `Sources/OpenCalcApp/OpenCalcApp.swift`, `Sources/OpenCalcApp/CalculatorButtonStyles.swift` | Complete | Light, Dark, AMOLED (pure black), System / Material You palettes; `ThemeResolver` style mapping and persistence |
| `OpenCalcApp.kt` | `Sources/OpenCalcApp/OpenCalcApp.swift` | Complete | App entry point, theme/sleep/idle-timer sync, scene phase history refresh |

## Screens & UI Ports

| Upstream File | iOS Swift Counterpart | Status | Notes |
|---|---|---|---|
| `activities/MainActivity.kt` | `Sources/OpenCalcCore/CalculatorViewModel.swift`, `Sources/OpenCalcApp/CalculatorView.swift`, `Sources/OpenCalcApp/KeypadView.swift`, `Sources/OpenCalcApp/HistoryPanelView.swift` | Complete | Cursor-aware `updateDisplay`, symbol replacement rules, paren auto-balancing, function-aware backspace, decimal backspace comma recalculation, live preview, `=` formatting & error display (`Syntax error`, `Domain error`, `Real number required`, `Can't divide by 0`, `Value too large`), auto-save without `=`, long-press backspace clear, long-press zero `00`/`000`, long-press result copy, haptics, `isIdleTimerDisabled`, portrait & landscape layouts |
| `activities/SettingsActivity.kt` + `res/xml/root_preferences.xml` | `Sources/OpenCalcApp/SettingsView.swift` | Complete | All General, Formatting, History, and Advanced preferences plus Theme, Numbering System, Scientific Mode, Precision, and History Size dialogs |
| `activities/AboutActivity.kt` + `layout/activity_about.xml` | `Sources/OpenCalcApp/AboutView.swift` | Complete | Help Us, Social, App Info categories, version display with 4-tap easter egg alert, donation sheet |
| `dialogs/DonationDialog.kt` | `Sources/OpenCalcApp/AboutView.swift` (`DonationView`) | Complete | PayPal, Buy Me a Coffee, GitHub Sponsors links |
| `layout/activity_main.xml` & `layout-land/activity_main.xml` | `CalculatorView.swift`, `KeypadView.swift` | Complete | Portrait 4-column + expandable 3-row scientific controls; Landscape 8-column scientific grid |
| `layout/history_item.xml` | `HistoryPanelView.swift` (`HistoryRowView`) | Complete | Calculation, result, relative date header, separator |
| `services/MyTileService.kt` | N/A (Android-only platform service) | Platform-specific | Android Quick Settings Tile launcher has no iOS equivalent; launch via app icon or Spotlight/Shortcuts |

## Unit & UI Test Ports

| Upstream Test | iOS XCTest / XCUITest Counterpart | Status |
|---|---|---|
| `ExpressionUnitTest.kt` (15 test methods) | `Tests/OpenCalcTests/ExpressionUnitTest.swift` | 100% ported + additional edge cases |
| `NumberFormatterTest.kt` (22 test methods) | `Tests/OpenCalcTests/NumberFormatterTest.swift` | 100% ported + additional edge cases |
| `MainActivityTests.kt` (portrait, landscape, recreate) | `UITests/OpenCalcUITests/MainActivityUITests.swift` | Ported + full UI interactions across calculator, history, settings, about |
| (Additional engine/state coverage) | `Tests/OpenCalcTests/BigDecimalAndCalculatorTests.swift`, `HistoryAndPreferencesTests.swift`, `CalculatorViewModelTests.swift` | Added comprehensive coverage for BigDecimal, domain errors, history persistence, preference migration, themes, text sizing, and ViewModel transitions |
