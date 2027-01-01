<!-- SPDX-License-Identifier: GPL-3.0-only -->
# OpenCalc Web PWA Parity Matrix

- Upstream Android repo: `clementwzk/OpenCalc` (`GPL-3.0-only`)
- iOS Swift reference port: `Sources/OpenCalcCore/` + `Sources/OpenCalcApp/` (5,279 source LOC)
- Web PWA implementation: `web/src/core/` + `web/src/ui/`

| Swift / Android Module | Web TypeScript Module | Status |
|---|---|---|
| `BigDecimal.swift` (743 LOC) | `web/src/core/bigdecimal.ts` | Complete: arbitrary-precision decimal arithmetic, exact terminating division, 8 rounding modes, `pow`, `sqrt`, scientific string formatting |
| `Expression.swift` (448 LOC) | `web/src/core/expression.ts` | Complete: symbol normalization, implicit multiplication, `√` parenthesis expansion, nested `%`, `!` factorial preprocessing, auto-closing parentheses, error state |
| `Calculator.swift` (595 LOC) | `web/src/core/calculator.ts` | Complete: recursive descent parser, DEG/RAD trig & inverse trig, hyperbolic/exp, ln/log10/log2, Lanczos Gamma factorial, exponentiation, modulo `#`, error reporting |
| `NumberFormatter.swift` (155 LOC) | `web/src/core/numberFormatter.ts` | Complete: international & Indian numbering systems, decimal & grouping separators, cursor-aware input formatting |
| `History.swift` (202 LOC) | `web/src/core/history.ts` | Complete: JSON history store (`localStorage`), relative date grouping (`Today` / `Yesterday` / `N days ago` / ...), trim, selective delete |
| `Preferences.swift` (200+ LOC) | `web/src/core/preferences.ts` | Complete: all 17 preference keys with exact upstream `darkempire78.opencalculator.*` keys, theme style mapping |
| `Themes.swift` (223 LOC) | `web/src/core/themes.ts` | Complete: Light, Dark, AMOLED, Material You Light/Dark palettes + CSS variables |
| `CalculatorViewModel.swift` (855 LOC) | `web/src/core/calculatorViewModel.ts` | Complete: full keypad/scientific/INV/parentheses/backspace/auto-save/equals/history state machine |
| `CalculatorView.swift` / `KeypadView.swift` / `SettingsView.swift` / `HistoryPanelView.swift` / `AboutView.swift` | `web/src/ui/app.ts` + `web/src/styles.css` + `web/index.html` | Complete: responsive portrait/landscape layouts, scientific drawer, sliding history drawer with delete, 17-setting modal, About with easter egg, Support modal, clipboard copy, keyboard shortcuts |
| PWA App Shell | `web/manifest.webmanifest` + `web/public/sw.js` + icons | Complete: installable standalone PWA with offline asset cache and 192/512 app icons |
