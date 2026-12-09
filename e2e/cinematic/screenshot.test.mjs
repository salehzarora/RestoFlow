import assert from 'node:assert/strict';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { chromium } from '@playwright/test';
import { screenshot } from './screenshot.ts';

test('full-page capture decodes offscreen images with hidden sections and rejects broken images', async t => {
  const directory = await mkdtemp(join(tmpdir(), 'cinematic-screenshot-'));
  t.after(() => rm(directory, { recursive: true, force: true }));
  const browser = await chromium.launch();
  t.after(() => browser.close());
  const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
  page.setDefaultTimeout(5000);
  await page.route('http://127.0.0.1/menu', route => route.fulfill({
    contentType: 'text/html',
    body: '<section hidden data-sf-module="sections"></section><div style="height:6000px"></div>' +
      '<section data-sf-module="sections"><img loading="lazy" src="/dish.svg" width="16" height="16"></section>',
  }));
  await page.route('http://127.0.0.1/dish.svg', route => route.fulfill({
    contentType: 'image/svg+xml', body: '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><rect width="16" height="16"/></svg>',
  }));
  await page.goto('http://127.0.0.1/menu');
  await page.evaluate(() => window.scrollTo(0, 100));
  const capture = join(directory, 'menu.png');
  await screenshot(page, capture);
  const png = await readFile(capture);
  assert.ok(png.readUInt32BE(20) > 6000, 'PNG includes the offscreen menu section');
  assert.deepEqual(await page.locator('img').evaluate(image => [image.complete, image.naturalWidth, image.loading]), [true, 16, 'lazy']);
  assert.equal(await page.evaluate(() => window.scrollY), 0);
  assert.equal(await page.locator('[data-cinematic-test-label]').count(), 0);

  await page.route('http://127.0.0.1/broken.png', route => route.fulfill({ contentType: 'image/png', body: 'invalid' }));
  await page.locator('img').evaluate(image => { image.src = '/broken.png'; });
  await assert.rejects(screenshot(page, join(directory, 'broken.png')), /decode/i);
  assert.equal(await page.locator('img').getAttribute('loading'), 'lazy');
});
