// SPDX-License-Identifier: GPL-3.0-only
// app.ts - Complete responsive OpenCalc PWA UI

import '../styles.css';
import { CalculatorViewModel } from '../core/calculatorViewModel';
import { historyItemRelativeLabel } from '../core/history';
import { NumberingSystem } from '../core/numberFormatter';
import {
  AppPreferences,
  HISTORY_SIZE_OPTIONS,
  PreferencesRepository,
  ScientificModeType,
} from '../core/preferences';
import {
  AppThemeIndex,
  DayNightMode,
  resolveColorScheme,
  resolvePalette,
  ThemeStyleOption,
} from '../core/themes';

const PRECISION_OPTIONS = [2, 4, 6, 8, 10, 12, 16, 20];

function applyPalette(vm: CalculatorViewModel): void {
  const systemDark =
    typeof window !== 'undefined' &&
    window.matchMedia &&
    window.matchMedia('(prefers-color-scheme: dark)').matches;
  const palette = resolvePalette(vm.preferences.theme, vm.preferences.forceDayNight, systemDark);
  const root = document.documentElement;
  root.style.setProperty('--bg', palette.background);
  root.style.setProperty('--fg', palette.foreground);
  root.style.setProperty('--popup-bg', palette.popupBackground);
  root.style.setProperty('--history-bg', palette.historyBackground);
  root.style.setProperty('--text-primary', palette.textPrimary);
  root.style.setProperty('--text-secondary', palette.textSecondary);
  root.style.setProperty('--text-tertiary', palette.textTertiary);
  root.style.setProperty('--btn-default', palette.buttonDefault);
  root.style.setProperty('--btn-symbol', palette.buttonSymbol);
  root.style.setProperty('--btn-clear', palette.buttonClear);
  root.style.setProperty('--btn-equals', palette.buttonEquals);
  root.style.setProperty('--separator', palette.separator);
  root.style.setProperty('--error', palette.errorColor);
  root.style.setProperty('--accent', palette.switchPrimary);
  root.style.setProperty('--surface-variant', palette.switchSurfaceVariant);
  const metaTheme = document.querySelector('meta[name="theme-color"]');
  if (metaTheme) metaTheme.setAttribute('content', palette.buttonSymbol);
}

function el<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  attrs: Record<string, string> = {},
  text?: string,
): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k === 'class') node.className = v;
    else node.setAttribute(k, v);
  }
  if (text !== undefined) node.textContent = text;
  return node;
}

let toastTimer: number | undefined;

function showToast(message: string): void {
  const existing = document.querySelector('.toast');
  if (existing) existing.remove();
  const toast = el('div', { class: 'toast', role: 'status' }, message);
  document.body.appendChild(toast);
  if (toastTimer !== undefined) window.clearTimeout(toastTimer);
  toastTimer = window.setTimeout(() => toast.remove(), 1600);
}

function createApp(root: HTMLElement): void {
  const vm = new CalculatorViewModel(window.localStorage, undefined, {
    copyToClipboard: (text) => {
      if (navigator.clipboard && navigator.clipboard.writeText) {
        void navigator.clipboard.writeText(text).catch(() => {});
      }
    },
  });

  const render = (): void => {
    applyPalette(vm);
    root.innerHTML = '';

    // Top bar
    const topBar = el('header', { class: 'top-bar' });
    const degreeBadge = el(
      'span',
      {
        class: `degree-badge${vm.scientificControlsVisible && vm.isScientificModeExpanded ? '' : ' hidden'}`,
        'data-testid': 'degree-badge',
      },
      vm.degreeBadgeLabel,
    );
    const topActions = el('div', { class: 'top-actions' });

    if (vm.isHistoryEnabled) {
      const historyBtn = el(
        'button',
        { class: 'icon-btn', 'data-testid': 'btn-history', 'aria-label': 'History', title: 'History' },
        '🕘',
      );
      historyBtn.addEventListener('click', () => {
        vm.isHistoryExpanded = !vm.isHistoryExpanded;
        render();
      });
      topActions.appendChild(historyBtn);
    }

    const menuBtn = el(
      'button',
      { class: 'icon-btn', 'data-testid': 'btn-menu', 'aria-label': 'Menu', title: 'Menu' },
      '⋮',
    );
    menuBtn.addEventListener('click', () => openMenuModal(vm, render));
    topActions.appendChild(menuBtn);

    topBar.append(degreeBadge, topActions);
    root.appendChild(topBar);

    // Display area
    const displayArea = el('section', { class: 'display-area' });
    const inputEl = el(
      'div',
      {
        class: `display-input${vm.isError ? ' error' : ''}`,
        'data-testid': 'display-input',
        'aria-label': 'Expression input',
      },
      vm.inputText || ' ',
    );
    inputEl.addEventListener('click', () => {
      vm.cursorPosition = vm.inputText.length;
      render();
    });

    const resultEl = el(
      'div',
      {
        class: `display-result${vm.isError ? ' error' : ''}`,
        'data-testid': 'display-result',
        'aria-label': 'Result',
      },
      vm.resultText || ' ',
    );
    let resultPressTimer: number | undefined;
    resultEl.addEventListener('pointerdown', () => {
      resultPressTimer = window.setTimeout(() => {
        if (vm.preferences.longClickToCopyValue && vm.resultText) {
          vm.copyText(vm.resultText);
          showToast(`Copied: ${vm.resultText}`);
        }
      }, 450);
    });
    resultEl.addEventListener('pointerup', () => {
      if (resultPressTimer !== undefined) window.clearTimeout(resultPressTimer);
    });
    resultEl.addEventListener('click', () => {
      if (vm.resultText) {
        vm.copyText(vm.resultText);
        showToast(`Copied: ${vm.resultText}`);
      }
    });

    displayArea.append(inputEl, resultEl);
    root.appendChild(displayArea);

    // Workspace
    const workspace = el('main', { class: 'workspace' });
    const keypad = el('section', {
      class: `keypad-container${vm.isHistoryExpanded && vm.isHistoryEnabled ? ' hidden' : ''}`,
    });

    if (vm.scientificControlsVisible) {
      const sciDrawer = el('div', { class: 'sci-drawer' });

      const row1 = el('div', { class: 'sci-row' });
      const addSci = (
        parent: HTMLElement,
        label: string,
        testId: string,
        fn: () => void,
        highlighted = false,
      ): void => {
        const btn = el(
          'button',
          {
            class: `btn sci${highlighted ? ' highlighted' : ''}`,
            'data-testid': testId,
          },
          label,
        );
        btn.addEventListener('click', () => {
          fn();
          render();
        });
        parent.appendChild(btn);
      };

      addSci(row1, vm.squareButtonLabel, 'btn-square', () => vm.squareButton());
      addSci(row1, 'π', 'btn-pi', () => vm.piButton());
      addSci(row1, 'xʸ', 'btn-exponent', () => vm.exponentButton());
      addSci(row1, '!', 'btn-factorial', () => vm.factorialButton());
      addSci(
        row1,
        vm.isScientificModeExpanded ? '▾' : '▸',
        'btn-sci-toggle',
        () => vm.scientistModeSwitchButton(),
      );
      sciDrawer.appendChild(row1);

      if (vm.isScientificModeExpanded) {
        const row2 = el('div', { class: 'sci-row' });
        addSci(row2, vm.degreeButtonLabel, 'btn-degree', () => vm.degreeButton());
        addSci(row2, vm.sineButtonLabel, 'btn-sin', () => vm.sineButton());
        addSci(row2, vm.cosineButtonLabel, 'btn-cos', () => vm.cosineButton());
        addSci(row2, vm.tangentButtonLabel, 'btn-tan', () => vm.tangentButton());
        sciDrawer.appendChild(row2);

        const row3 = el('div', { class: 'sci-row' });
        addSci(row3, 'INV', 'btn-inv', () => vm.invButton(), vm.isInvActive);
        addSci(row3, 'e', 'btn-e', () => vm.eButton());
        addSci(row3, vm.naturalLogarithmButtonLabel, 'btn-ln', () => vm.naturalLogarithmButton());
        addSci(row3, vm.logarithmButtonLabel, 'btn-log', () => vm.logarithmButton());
        addSci(row3, vm.log2ButtonLabel, 'btn-log2', () => vm.log2Button());
        sciDrawer.appendChild(row3);
      }
      keypad.appendChild(sciDrawer);
    }

    // Main keypad grid
    const grid = el('div', { class: 'main-grid' });
    const addBtn = (label: string, testId: string, cls: string, fn: () => void): void => {
      const b = el('button', { class: `btn ${cls}`, 'data-testid': testId }, label);
      b.addEventListener('click', () => {
        fn();
        render();
      });
      grid.appendChild(b);
    };

    if (vm.preferences.splitParenthesisButton) {
      addBtn('(', 'btn-lparen', 'symbol', () => vm.leftParenthesisButton());
      addBtn(')', 'btn-rparen', 'symbol', () => vm.rightParenthesisButton());
    } else {
      addBtn('AC', 'btn-clear', 'clear', () => vm.clearButton());
      addBtn('( )', 'btn-parens', 'symbol', () => vm.parenthesesButton());
    }
    addBtn('%', 'btn-percent', 'symbol', () => vm.percentButton());
    addBtn('÷', 'btn-divide', 'symbol', () => vm.divideButton());

    for (const d of ['7', '8', '9']) {
      addBtn(d, `btn-${d}`, '', () => vm.appendDigit(d));
    }
    addBtn('×', 'btn-multiply', 'symbol', () => vm.multiplyButton());

    for (const d of ['4', '5', '6']) {
      addBtn(d, `btn-${d}`, '', () => vm.appendDigit(d));
    }
    addBtn('−', 'btn-subtract', 'symbol', () => vm.subtractButton());

    for (const d of ['1', '2', '3']) {
      addBtn(d, `btn-${d}`, '', () => vm.appendDigit(d));
    }
    addBtn('+', 'btn-add', 'symbol', () => vm.addButton());

    const backspaceBtn = (): void =>
      addBtn('⌫', 'btn-backspace', '', () => vm.backspaceButton());
    const zeroBtn = (): void => addBtn('0', 'btn-0', '', () => vm.appendZero());
    const pointBtn = (): void => addBtn('.', 'btn-point', '', () => vm.pointButton());
    const equalsBtn = (): void => addBtn('=', 'btn-equals', 'equals', () => vm.equalsButton());

    if (vm.preferences.moveBackButtonLeft) {
      backspaceBtn();
      zeroBtn();
      pointBtn();
      equalsBtn();
    } else {
      zeroBtn();
      pointBtn();
      backspaceBtn();
      equalsBtn();
    }

    keypad.appendChild(grid);
    workspace.appendChild(keypad);

    // History panel
    if (vm.isHistoryEnabled) {
      const panel = el('section', {
        class: `history-panel${vm.isHistoryExpanded ? ' expanded' : ''}`,
        'data-testid': 'history-panel',
      });
      const toggle = el('button', { class: 'history-toggle', 'data-testid': 'btn-history-toggle' });
      toggle.appendChild(el('span', { class: 'history-handle' }));
      if (!vm.isHistoryExpanded && vm.history.length > 0) {
        toggle.appendChild(el('span', {}, `Show history (${vm.history.length})`));
      } else if (vm.isHistoryExpanded) {
        toggle.appendChild(el('span', {}, 'Hide history'));
      }
      toggle.addEventListener('click', () => {
        vm.isHistoryExpanded = !vm.isHistoryExpanded;
        render();
      });
      panel.appendChild(toggle);

      if (vm.isHistoryExpanded) {
        const list = el('div', { class: 'history-list', 'data-testid': 'history-list' });
        if (vm.history.length === 0) {
          list.appendChild(el('div', { class: 'history-empty' }, 'No History Available'));
        } else {
          const now = Date.now();
          vm.history.forEach((item, idx) => {
            const row = el('div', { class: 'history-item', 'data-history-id': item.id });
            const rel = historyItemRelativeLabel(item, now);
            const prevRel = idx > 0 ? historyItemRelativeLabel(vm.history[idx - 1], now) : '';
            if (rel && rel !== prevRel) {
              row.appendChild(el('span', { class: 'history-time' }, rel));
            }
            const buttons = el('div', { class: 'history-row-buttons' });
            const calcBtn = el('button', { class: 'history-value-btn calc' }, item.calculation);
            calcBtn.addEventListener('click', () => {
              vm.restoreCalculationFromHistory(item);
              render();
            });
            const resBtn = el(
              'button',
              { class: 'history-value-btn res' },
              `= ${item.result}`,
            );
            resBtn.addEventListener('click', () => {
              vm.restoreResultFromHistory(item);
              render();
            });
            buttons.append(calcBtn, resBtn);
            if (vm.preferences.deleteHistoryOnSwipe) {
              const delBtn = el(
                'button',
                { class: 'history-delete-btn', 'data-testid': `del-${item.id}`, title: 'Delete' },
                '✕',
              );
              delBtn.addEventListener('click', () => {
                vm.deleteHistoryItem(item.id);
                render();
              });
              buttons.appendChild(delBtn);
            }
            row.appendChild(buttons);
            list.appendChild(row);
          });
        }
        panel.appendChild(list);
      }
      workspace.appendChild(panel);
    }

    root.appendChild(workspace);
  };

  // Keyboard support
  window.addEventListener('keydown', (ev) => {
    if (document.querySelector('.modal-backdrop')) return;
    const k = ev.key;
    if (k >= '0' && k <= '9') {
      vm.appendDigit(k);
      render();
    } else if (k === '.') {
      vm.pointButton();
      render();
    } else if (k === '+') {
      vm.addButton();
      render();
    } else if (k === '-') {
      vm.subtractButton();
      render();
    } else if (k === '*') {
      vm.multiplyButton();
      render();
    } else if (k === '/') {
      vm.divideButton();
      render();
    } else if (k === '(') {
      vm.leftParenthesisButton();
      render();
    } else if (k === ')') {
      vm.rightParenthesisButton();
      render();
    } else if (k === '%') {
      vm.percentButton();
      render();
    } else if (k === '!') {
      vm.factorialButton();
      render();
    } else if (k === 'Enter' || k === '=') {
      ev.preventDefault();
      vm.equalsButton();
      render();
    } else if (k === 'Backspace') {
      vm.backspaceButton();
      render();
    } else if (k === 'Escape') {
      vm.clearButton();
      render();
    }
  });

  render();
}

function openModal(
  title: string,
  headerActionLabel: string,
  buildBody: (body: HTMLElement, close: () => void) => void,
  onClose?: () => void,
): void {
  const backdrop = el('div', { class: 'modal-backdrop', role: 'dialog', 'aria-modal': 'true' });
  const card = el('div', { class: 'modal-card' });
  const header = el('div', { class: 'modal-header' });
  header.appendChild(el('h2', {}, title));
  const closeBtn = el('button', { class: 'btn sci', 'data-testid': 'modal-close' }, headerActionLabel);
  const close = (): void => {
    backdrop.remove();
    onClose?.();
  };
  closeBtn.addEventListener('click', close);
  header.appendChild(closeBtn);
  const body = el('div', { class: 'modal-body' });
  buildBody(body, close);
  card.append(header, body);
  backdrop.appendChild(card);
  backdrop.addEventListener('click', (e) => {
    if (e.target === backdrop) close();
  });
  document.body.appendChild(backdrop);
}

function openMenuModal(vm: CalculatorViewModel, render: () => void): void {
  openModal('OpenCalc', 'Close', (body, close) => {
    const mk = (label: string, id: string, fn: () => void): void => {
      const b = el('button', { class: 'btn', 'data-testid': id, style: 'width:100%;min-height:44px;' }, label);
      b.addEventListener('click', () => {
        close();
        fn();
      });
      body.appendChild(b);
    };
    mk('Clear history', 'menu-clear-history', () => {
      if (vm.history.length === 0) {
        showToast('History is already empty');
      } else {
        vm.clearHistory();
        showToast('History cleared');
        render();
      }
    });
    mk('Settings', 'menu-settings', () => openSettingsModal(vm, render));
    mk('About', 'menu-about', () => openAboutModal());
    mk('Support us', 'menu-support', () => openSupportModal());
  });
}

function openSettingsModal(vm: CalculatorViewModel, render: () => void): void {
  const prefsRepo = new PreferencesRepository(window.localStorage);
  const prefs = vm.preferences;
  const working: AppPreferences = { ...prefs };

  openModal(
    'Settings',
    'Done',
    (body) => {
      const addSection = (title: string): HTMLElement => {
        const s = el('div', { class: 'setting-section' });
        s.appendChild(el('h3', {}, title));
        body.appendChild(s);
        return s;
      };
      const addToggle = (
        parent: HTMLElement,
        label: string,
        testId: string,
        get: () => boolean,
        set: (v: boolean) => void,
      ): void => {
        const row = el('label', { class: 'setting-row' });
        row.appendChild(el('span', {}, label));
        const input = el('input', { type: 'checkbox', 'data-testid': testId });
        input.checked = get();
        input.addEventListener('change', () => {
          set(input.checked);
          vm.preferences = working;
          vm.saveAndReloadPreferences();
          render();
        });
        row.appendChild(input);
        parent.appendChild(row);
      };
      const addSelect = (
        parent: HTMLElement,
        label: string,
        testId: string,
        options: { value: string; label: string }[],
        current: string,
        onPick: (v: string) => void,
      ): void => {
        const row = el('label', { class: 'setting-row' });
        row.appendChild(el('span', {}, label));
        const sel = el('select', { 'data-testid': testId });
        for (const opt of options) {
          const o = el('option', { value: opt.value }, opt.label);
          if (opt.value === current) o.selected = true;
          sel.appendChild(o);
        }
        sel.addEventListener('change', () => {
          onPick(sel.value);
          vm.preferences = working;
          vm.saveAndReloadPreferences();
          render();
        });
        row.appendChild(sel);
        parent.appendChild(row);
      };

      const general = addSection('GENERAL');
      const styleOpt = prefsRepo.selectedStyleOption(working);
      addSelect(
        general,
        'Theme',
        'setting-theme',
        [
          { value: String(ThemeStyleOption.System), label: 'System' },
          { value: String(ThemeStyleOption.Light), label: 'Light' },
          { value: String(ThemeStyleOption.Dark), label: 'Dark' },
          { value: String(ThemeStyleOption.Amoled), label: 'Amoled' },
        ],
        String(styleOpt),
        (v) => {
          const updated = prefsRepo.applyThemeStyle(
            working,
            Number(v) as ThemeStyleOption,
          );
          Object.assign(working, updated);
        },
      );

      addSelect(
        general,
        'Numbering System',
        'setting-numbering',
        [
          { value: String(NumberingSystem.International), label: 'International Numbering System' },
          { value: String(NumberingSystem.Indian), label: 'Indian Numbering System' },
        ],
        String(working.numberingSystem),
        (v) => {
          working.numberingSystem = Number(v) as NumberingSystem;
        },
      );

      addToggle(
        general,
        'Vibration',
        'setting-vibration',
        () => working.vibrationMode,
        (v) => {
          working.vibrationMode = v;
        },
      );
      addToggle(
        general,
        'Radians by default',
        'setting-radians',
        () => working.useRadiansByDefault,
        (v) => {
          working.useRadiansByDefault = v;
        },
      );
      addSelect(
        general,
        'Scientific mode',
        'setting-scientific',
        [
          { value: String(ScientificModeType.NotActive), label: 'Deactivate scientific mode' },
          { value: String(ScientificModeType.Active), label: 'Activate scientific mode' },
          { value: String(ScientificModeType.Off), label: 'Hide scientific mode' },
        ],
        String(working.scientificMode),
        (v) => {
          working.scientificMode = Number(v) as ScientificModeType;
        },
      );
      addToggle(
        general,
        'Split parentheses button',
        'setting-split-parens',
        () => working.splitParenthesisButton,
        (v) => {
          working.splitParenthesisButton = v;
        },
      );
      addToggle(
        general,
        'Add modulo button',
        'setting-modulo',
        () => working.addModuloButton,
        (v) => {
          working.addModuloButton = v;
        },
      );
      addToggle(
        general,
        'Move Backspace to Left',
        'setting-backspace-left',
        () => working.moveBackButtonLeft,
        (v) => {
          working.moveBackButtonLeft = v;
        },
      );

      const formatting = addSection('FORMATTING');
      addSelect(
        formatting,
        'Decimal places',
        'setting-precision',
        PRECISION_OPTIONS.map((n) => ({ value: String(n), label: String(n) })),
        String(working.numberPrecision),
        (v) => {
          working.numberPrecision = Number(v);
        },
      );
      addToggle(
        formatting,
        'Scientific notation',
        'setting-sci-notation',
        () => working.scientificNotation,
        (v) => {
          working.scientificNotation = v;
        },
      );

      const historySec = addSection('HISTORY');
      addSelect(
        historySec,
        'Results saved in history',
        'setting-history-size',
        HISTORY_SIZE_OPTIONS.map((o) => ({ value: String(o.value), label: o.label })),
        String(working.historySize),
        (v) => {
          working.historySize = Number(v);
        },
      );
      addToggle(
        historySec,
        'Allow selective history deletion',
        'setting-swipe-delete',
        () => working.deleteHistoryOnSwipe,
        (v) => {
          working.deleteHistoryOnSwipe = v;
        },
      );
      addToggle(
        historySec,
        'Automatically save calculations',
        'setting-auto-save',
        () => working.autoSaveWithoutEqual,
        (v) => {
          working.autoSaveWithoutEqual = v;
        },
      );

      const adv = addSection('ADVANCED');
      addToggle(
        adv,
        'Long press to copy value',
        'setting-long-copy',
        () => working.longClickToCopyValue,
        (v) => {
          working.longClickToCopyValue = v;
        },
      );
      addToggle(
        adv,
        'Keep device awake',
        'setting-keep-awake',
        () => working.preventPhoneFromSleeping,
        (v) => {
          working.preventPhoneFromSleeping = v;
        },
      );
    },
    () => {
      vm.preferences = { ...working };
      vm.saveAndReloadPreferences();
      render();
    },
  );
}

function openAboutModal(): void {
  openModal('About OpenCalc', 'Close', (body) => {
    const version = el('div', {
      style: 'font-size:20px;font-weight:600;cursor:pointer;',
      'data-testid': 'about-version',
    }, 'OpenCalc Web PWA v1.0.0');
    let taps = 0;
    version.addEventListener('click', () => {
      taps++;
      if (taps >= 3) {
        showToast('Thanks for using OpenCalc ❤️');
        taps = 0;
      }
    });
    body.append(
      version,
      el(
        'p',
        {},
        'Open-source offline high-precision calculator ported from clementwzk/OpenCalc (GPL-3.0-only).',
      ),
    );
    const links = el('div', { class: 'about-links' });
    const gh = el('a', { href: 'https://github.com/clementwzk/OpenCalc', target: '_blank', rel: 'noopener' }, 'GitHub');
    const discord = el('a', { href: 'https://discord.gg/6XujH8Vd6p', target: '_blank', rel: 'noopener' }, 'Discord');
    const license = el('a', { href: 'https://www.gnu.org/licenses/gpl-3.0.html', target: '_blank', rel: 'noopener' }, 'GNU GPLv3');
    links.append(gh, discord, license);
    body.appendChild(links);
  });
}

function openSupportModal(): void {
  openModal('Support Us', 'Close', (body) => {
    body.appendChild(
      el('p', {}, 'OpenCalc is free and open source under GNU GPLv3. Support upstream development via clementwzk/OpenCalc.'),
    );
    const links = el('div', { class: 'about-links' });
    links.append(
      el('a', { href: 'https://github.com/clementwzk/OpenCalc', target: '_blank', rel: 'noopener' }, 'Support Upstream'),
    );
    body.appendChild(links);
  });
}

const mount = document.getElementById('app');
if (mount) createApp(mount);

if ('serviceWorker' in navigator) {
  window.addEventListener('load', () => {
    void navigator.serviceWorker.register('./sw.js').catch(() => {});
  });
}

// Silence unused enum warnings when resolving theme helper
void resolveColorScheme;
void AppThemeIndex;
void DayNightMode;
