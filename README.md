<!-- SPDX-License-Identifier: GPL-3.0-only -->
# OpenCalc iOS

Native iOS (Swift + SwiftUI) port of [OpenCalc](https://github.com/clementwzk/OpenCalc) by Darkempire78 / clementwzk.

## Features

- **High-Precision Decimal Engine**: Custom arbitrary-precision `BigDecimal` in Swift replacing Java `BigDecimal` / `BigInteger`, supporting configurable decimal precision (0 to ∞), half-even/half-down rounding, exact terminating division, and scientific notation.
- **Full Expression Parser & Preprocessor**: Faithful port of OpenCalc's `Expression` tokenizer/cleaner (implicit multiplication, square-root brackets, nested percentages, factorial expansion, inverse trig tokens, automatic parenthesis closing) and `Calculator` evaluator (trig in degrees/radians, hyperbolic/inverse functions, `sin`/`cos`/`tan`, `arcsi`/`arcco`/`arcta`, `ln`/`logten`/`logtwo`/`xp`, Lanczos Gamma factorial for non-integers, powers, modulo `#`, error detection).
- **Number Formatter**: International and Indian numbering systems, decimal/grouping separator handling, cursor-aware input formatting.
- **Portrait & Landscape Layouts**: Adaptive portrait 4-column keypad with expandable 3-row scientific drawer, plus landscape 8-column scientific grid.
- **Scientific Mode**: 3 modes (Deactivate, Activate, Hide), `DEG`/`RAD` toggle, `INV` toggle (`sin⁻¹`/`cos⁻¹`/`tan⁻¹`, `e^`, `10^`, `2^`, `#`/`x²`), modulo button toggle.
- **Sliding History Panel**: Persistent JSON history with relative date grouping, tap calculation/result to wrap in parentheses and insert into display, long-press to copy, swipe-to-delete (configurable), clear history, configurable history size (0–∞) and auto-save without pressing `=`.
- **Themes**: System with Material You palette adaptation, Light, Dark, and pure-black AMOLED theme matching upstream color definitions.
- **Complete Settings Screen**: Every preference from `root_preferences.xml` — Vibration, Radians by default, Scientific mode, Split parentheses button, Add modulo button, Show on Lock Screen, Move Backspace to Left, Number of decimal places, Scientific notation, History size, Selective swipe deletion, Auto-save calculations, Long press to copy, Keep device awake, Numbering System, Theme.
- **About & Support Screens**: Version with tap easter egg ("Thanks for using OpenCalc ❤️"), GitHub/Discord/Weblate/Rate/License/Privacy links, and Support Us donation options.

## License

Licensed under **GPL-3.0-only**. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
