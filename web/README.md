<!-- SPDX-License-Identifier: GPL-3.0-only -->
# OpenCalc Web PWA

Installable offline Progressive Web App (PWA) port of **OpenCalc** (`clementwzk/OpenCalc`, `GPL-3.0-only`), implementing the full high-precision calculator engine and UI in TypeScript + Vite + Canvas/DOM + Service Worker.

## Features

- Arbitrary-precision `BigDecimal` decimal engine and full `Expression` + `Calculator` evaluator
- Complete scientific drawer, `DEG`/`RAD`, `INV`, `π`, `e`, `sin`/`cos`/`tan`/inverse trig, `ln`/`log`/`log₂`/`exp`/`10^x`/`2^x`, powers, modulo `#`, factorial (`!`), square root (`√`), percentages
- Sliding calculation history drawer backed by `localStorage` with relative date grouping, restore-to-input, copy, selective deletion, and configurable history limit (`0..∞`)
- All 17 upstream settings, 4 themes (System, Light, Dark, AMOLED), International & Indian numbering systems
- Installable PWA with Service Worker offline cache (`web/public/sw.js`) and app manifest (`web/manifest.webmanifest`)

## Development & Verification

```bash
cd web
npm ci
npm run typecheck
npm run test -- --run --coverage
npm run build
npm run test:e2e
```

Repository hygiene and LOC parity check:

```bash
python3 tools/web_tidy.py --spdx GPL-3.0-only --max-swift-loc 5279 --min-ratio 0.55
```
