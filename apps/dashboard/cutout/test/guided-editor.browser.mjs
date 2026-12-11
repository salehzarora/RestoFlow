// Run after npm run prepare. Exercises the shipped Dashboard bridge and native
// dialog with synthetic files only, including the full-size PNG returned to Dart.
import test from 'node:test';
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { chromium } from '@playwright/test';

test('edit, undo, export and owner cancellation at reduced working resolution', async t => {
  const root = new URL('../../web/product-cutout/', import.meta.url);
  const server = createServer(async (req, res) => {
    if (req.url === '/') {
      res.writeHead(200, { 'Content-Type': 'text/html' });
      return res.end('<!doctype html><script src="/bootstrap.js"></script>');
    }
    if (!/^\/[a-zA-Z0-9/._-]+$/.test(req.url) || req.url.includes('..')) {
      res.writeHead(404); return res.end();
    }
    try {
      const file = await readFile(new URL(req.url.slice(1), root));
      res.writeHead(200, { 'Content-Type': req.url.endsWith('.css') ? 'text/css' : 'application/javascript' });
      res.end(file);
    } catch { res.writeHead(404); res.end(); }
  });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  t.after(() => new Promise(resolve => server.close(resolve)));
  const browser = await chromium.launch(process.env.CHROME_CHANNEL ? { channel: process.env.CHROME_CHANNEL } : {});
  t.after(() => browser.close());
  const page = await browser.newPage({ viewport: { width: 800, height: 720 } });
  await page.goto('http://127.0.0.1:' + server.address().port);
  await page.evaluate(async () => {
    const canvas = document.createElement('canvas');
    canvas.width = 1920; canvas.height = 480;
    const ctx = canvas.getContext('2d');
    const png = async () => new Uint8Array(await (await new Promise(resolve => canvas.toBlob(resolve))).arrayBuffer());
    ctx.fillStyle = '#ae5730'; ctx.fillRect(0, 0, canvas.width, canvas.height);
    window.original = await png();
    for (let x = 1; x < canvas.width; x += 2) ctx.clearRect(x, 0, 1, canvas.height);
    window.candidate = await png();
    window.originalCopy = window.original.slice();
    window.startEdit = () => {
      window.edited = window.bizbotEditProductCutout(window.original, window.candidate, 'en', 'this-item');
    };
    window.startEdit();
  });
  const dialog = page.getByRole('dialog', { name: 'Edit cutout' });
  await dialog.waitFor();
  const canvas = dialog.locator('.bb-cut-original canvas');
  const rect = await canvas.boundingBox();
  async function at(x, y) {
    await page.mouse.click(rect.x + rect.width * x / 1920, rect.y + rect.height * y / 480);
  }
  await dialog.getByRole('button', { name: 'Eraser', exact: true }).click();
  await at(400, 240);
  await dialog.getByRole('button', { name: 'Undo' }).click();
  assert.equal(await dialog.getByRole('button', { name: 'Use preview' }).isDisabled(), true);
  await at(400, 240);
  await dialog.getByRole('button', { name: 'Restore brush' }).click();
  await at(1000, 240);
  await dialog.getByRole('button', { name: 'Use preview' }).click();
  const state = await page.evaluate(async () => {
    const bytes = await window.edited;
    const bitmap = await createImageBitmap(new Blob([bytes], {type: 'image/png'}));
    const canvas = new OffscreenCanvas(bitmap.width, bitmap.height);
    const ctx = canvas.getContext('2d');
    ctx.drawImage(bitmap, 0, 0);
    const alpha = x => ctx.getImageData(x, 240, 1, 1).data[3];
    const result = [bitmap.width, bitmap.height, ...[400, 401, 1000, 1001, 1100, 1101].map(alpha)];
    bitmap.close();
    return { result, sourceIntact: window.original.every((v, i) => v === window.originalCopy[i]) };
  });
  assert.deepEqual(state, { result: [1920, 480, 0, 0, 255, 255, 255, 0], sourceIntact: true });
  await page.evaluate(() => window.startEdit());
  await dialog.waitFor();
  await page.evaluate(() => window.bizbotProductCutout.cancel('different-item'));
  assert.equal(await dialog.isVisible(), true);
  await page.evaluate(() => window.bizbotProductCutout.cancel('this-item'));
  assert.equal(await page.evaluate(() => window.edited), null);
  assert.equal(await dialog.count(), 0);
});
