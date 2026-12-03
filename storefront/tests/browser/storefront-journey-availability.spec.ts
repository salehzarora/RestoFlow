import { test, expect, type Page } from '@playwright/test';
import { mkdirSync } from 'node:fs';
import path from 'node:path';
import { storefrontMessages } from '../../src/i18n/storefront';
import { SYNTH_IDS, SYNTH_MEDIA_PATH } from '../support/envelope.mjs';

const base = process.env.SF_WEB_ORDER_BASE!;
const evidence = process.env.SF_WEB_ORDER_RUN_DIR!;
const project = 'https://oqmevrndtivqxgyvcmwy.supabase.co';
async function screenshot(page: Page, name: string) {
  const dir = path.join(evidence, 'screenshots');
  mkdirSync(dir, { recursive: true });
  await page.screenshot({ path: path.join(dir, name + '.png'), animations: 'disabled' });
}

test.use({ viewport: { width: 390, height: 844 }, timezoneId: 'America/Los_Angeles' });

test('a failed published menu photo recovers on weak online Wi-Fi, without refreshing the page', async ({ page, context }) => {
  let allowPhoto = false;
  let attempts = 0;
  let documents = 0;
  const external: string[] = [];
  const photoUrl = project + SYNTH_MEDIA_PATH;
  await context.route('**/*', async route => {
    const request = route.request();
    if (request.url().startsWith(base + '/')) {
      if (request.isNavigationRequest() && request.frame() === page.mainFrame()) documents++;
      return route.continue();
    }
    if (request.url() !== photoUrl) {
      external.push(new URL(request.url()).origin);
      return route.abort('blockedbyclient');
    }
    attempts++;
    if (!allowPhoto) return route.abort('connectionreset');
    return route.fulfill({ contentType: 'image/webp', path: path.join(process.env.SF_WEB_ORDER_ORIGINAL!,
      'public/cinematic-preview/originals/f199fe04-a3f3-44f6-b9e3-603a624effd3.webp') });
  });
  await page.goto('/s/sf-browser-journey-photo/menu');
  const item = page.locator(`[data-sf-item="${SYNTH_IDS.burger}"]`).filter({ has: page.locator('img') }).first();
  const image = item.locator('img').first();
  await image.scrollIntoViewIfNeeded();
  await expect.poll(() => image.evaluate(el => {
    const img = el as HTMLImageElement;
    return img.complete && img.naturalWidth === 0 && navigator.onLine;
  })).toBe(true);
  expect(attempts).toBeGreaterThan(0);
  const unpictured = page.getByRole('button', { name: 'Synth Cola', exact: true });
  await expect(unpictured).toBeVisible();
  await expect(unpictured.locator('img')).toHaveCount(0);
  await screenshot(page, 'ar-menu-photo-interrupted');
  const failedAttempts = attempts;
  allowPhoto = true;
  await expect.poll(() => image.evaluate(el => (el as HTMLImageElement).naturalWidth)).toBeGreaterThan(0);
  await expect(page.getByText('عادت صور المنيو', { exact: true }).first()).toBeVisible();
  expect(attempts).toBeGreaterThan(failedAttempts);
  expect(documents).toBe(1);
  await expect(unpictured.locator('img')).toHaveCount(0);
  expect(external).toEqual([]);
  await screenshot(page, 'ar-menu-photo-recovered');
});

for (const locale of ['ar', 'he', 'en'] as const) {
  test(locale + ' pickup availability respects the branch reopening time, a manual pause and an unknown return', async ({ page, context }) => {
    const m = storefrontMessages(locale);
    const prefix = locale === 'ar' ? '' : '/' + locale;
    const remote: string[] = [];
    await context.route('**/*', route => {
      if (route.request().url().startsWith(base + '/')) return route.continue();
      remote.push(new URL(route.request().url()).origin);
      return route.abort('blockedbyclient');
    });
    for (const fixture of ['scheduled', 'paused', 'unknown']) {
      const slug = 'sf-browser-journey-' + fixture;
      const state = fixture === 'paused' ? 'paused' : 'closed';
      const cartPath = prefix + '/s/' + slug + '/cart';
      await page.goto(cartPath);
      const banner = page.locator(`[data-sf-banner="${state}"]`);
      await expect(banner).toBeVisible();
      await expect(banner).toContainText(state === 'paused' ? m.pausedTitle : m.closedTitle);
      await expect(page.locator('[data-sf-banner="ordering-off"]')).toHaveCount(0);
      if (fixture === 'scheduled') {
        // Friday 23:30 UTC is Saturday 01:30 in Jerusalem during January.
        await expect(banner).toContainText(m.weekday6);
        await expect(banner).toContainText('01:30');
      } else {
        await expect(banner).toContainText(state === 'paused' ? m.pausedBody : m.closedBodyNoHours);
        await expect(banner).not.toContainText(/\d{2}:\d{2}|\{[rt]\}/);
      }
      if (locale === 'ar') await screenshot(page, 'ar-pickup-' + fixture);
      await page.locator('[data-sf-browse]').click();
      await expect(page).toHaveURL(base + prefix + '/s/' + slug + '/menu');
      await expect(page.locator(`[data-sf-notice="${state}"]`)).toBeVisible();
      await expect(page.locator(`[data-sf-item="${SYNTH_IDS.burger}"]`).first()).toBeVisible();
    }
    expect(remote).toEqual([]);
  });
}
