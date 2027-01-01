// SPDX-License-Identifier: GPL-3.0-only
import { expect, test } from '@playwright/test';

test('calculates arithmetic, scientific functions, history, and persists settings', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByTestId('display-input')).toBeVisible();

  // 12 + 3 * 4 = 24
  await page.getByTestId('btn-1').click();
  await page.getByTestId('btn-2').click();
  await page.getByTestId('btn-add').click();
  await page.getByTestId('btn-3').click();
  await page.getByTestId('btn-multiply').click();
  await page.getByTestId('btn-4').click();
  await expect(page.getByTestId('display-result')).toHaveText('24');
  await page.getByTestId('btn-equals').click();
  await expect(page.getByTestId('display-input')).toHaveText('24');

  // Open history panel and verify saved entry
  await page.getByTestId('btn-history').click();
  await expect(page.getByTestId('history-list')).toContainText('12+3×4');
  await expect(page.getByTestId('history-list')).toContainText('24');
  await page.getByTestId('btn-history').click();

  // Open Settings, switch to scientific mode and dark theme, verify persistence across reload
  await page.getByTestId('btn-menu').click();
  await page.getByTestId('menu-settings').click();
  await page.getByTestId('setting-scientific').selectOption('1');
  await page.getByTestId('setting-theme').selectOption('2');
  await page.getByTestId('modal-close').click();

  // Now scientific drawer is active: test sqrt(16) = 4
  await page.getByTestId('btn-clear').click();
  await page.getByTestId('btn-square').click();
  await page.getByTestId('btn-1').click();
  await page.getByTestId('btn-6').click();
  await page.getByTestId('btn-equals').click();
  await expect(page.getByTestId('display-input')).toHaveText('4');

  await page.reload();
  await expect(page.getByTestId('btn-sci-toggle')).toBeVisible();
  const bg = await page.evaluate(() => getComputedStyle(document.documentElement).getPropertyValue('--bg').trim());
  expect(bg.toLowerCase()).toBe('#121212');

  // PWA manifest & Service Worker registration
  const manifestHref = await page.locator('link[rel="manifest"]').getAttribute('href');
  expect(manifestHref).toContain('manifest');
  expect(manifestHref).toMatch(/\.webmanifest$/);
});
