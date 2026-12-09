import type { Page } from '@playwright/test';

export async function screenshot(page: Page, path: string): Promise<void> {
  await page.evaluate(async () => {
    const images = Array.from(document.images);
    const lazyImages = images.filter(image => image.loading === 'lazy');
    // A full-page capture needs offscreen images even when their section is hidden or moving.
    try {
      for (const image of lazyImages) image.loading = 'eager';
      await document.fonts.ready;
      await Promise.all(images.map(image => image.decode()));
    } finally {
      for (const image of lazyImages) image.loading = 'lazy';
    }
    window.scrollTo({ top: 0, left: 0, behavior: 'instant' });
    const label = document.createElement('div');
    label.textContent = 'ISOLATED CI — SYNTHETIC TEST DATA';
    label.setAttribute('data-cinematic-test-label', '');
    Object.assign(label.style, { position: 'fixed', bottom: '0', left: '0', zIndex: '2147483647', background: '#fff', color: '#111', padding: '8px', font: '12px sans-serif' });
    document.body.appendChild(label);
  });
  try {
    await page.screenshot({ path, fullPage: true });
  } finally {
    await page.locator('[data-cinematic-test-label]').evaluateAll(nodes => nodes.forEach(node => node.remove()));
  }
}
