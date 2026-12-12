import './support/ts-resolver.mjs';
import assert from 'node:assert/strict';
import { test } from 'node:test';
const { carouselImageSources } = await import('../src/ui/storefront/home/productImage.ts');
const { visibleBounds, fitCutout } = await import('../src/ui/storefront/home/cutoutBounds.ts');

test('transparent padding is excluded without discarding a detached ingredient or enlarging an opaque photograph', () => {
  const pixels = new Uint8ClampedArray(10 * 10 * 4);
  assert.equal(visibleBounds(pixels, 10), null);
  pixels[3] = 5;
  pixels[(2 * 10 + 6) * 4 + 3] = 120;
  for (let y = 5; y < 8; y++) for (let x = 1; x < 9; x++) pixels[(y * 10 + x) * 4 + 3] = 255;
  assert.deepEqual(visibleBounds(pixels, 10), { width: .8, height: .6, x: .5, y: .5 });
  assert.equal(visibleBounds(pixels.fill(255), 10), null);
});

test('a low subject on a portrait canvas is centred and fits the photo area across phone rotations', () => {
  const subject = { width: .7, height: .38, x: .54, y: .58 };
  for (const [width, height] of [[210, 150], [262, 183], [430, 220]]) {
    const fit = fitCutout(subject, .75, width, height);
    assert.ok(fit.zoom > 1 && fit.zoom <= 3);
    assert.ok(fit.sourceWidth * subject.width <= width);
    assert.ok(fit.sourceWidth / .75 * subject.height <= height);
    assert.ok(Math.abs(fit.x + (subject.x - .5) * fit.sourceWidth) < .01);
    assert.ok(Math.abs(fit.y + (subject.y - .5) * fit.sourceWidth / .75) < .01);
  }
  assert.equal(fitCutout({ width: .95, height: .98, x: .5, y: .5 }, .75, 262, 183), null);
});

test('legacy product sources are unchanged until validated variants exist', () => {
  assert.deepEqual(carouselImageSources({ image: '/existing.webp' }, true), {});
  assert.deepEqual(carouselImageSources({ image: '/existing.webp', imageVariants: [] }, false), {});
});

test('native small sources keep their actual width descriptors and input data', () => {
  const imageVariants = Object.freeze([
    Object.freeze({ url: '/small.webp', width: 120, height: 180 }),
  ]);
  const item = Object.freeze({ image: '/small.webp', imageVariants });
  assert.equal(carouselImageSources(item, true).srcSet, '/small.webp 120w');
  assert.equal(carouselImageSources(item, false).srcSet, '/small.webp 120w');
  assert.equal(item.imageVariants, imageVariants);
});

test('only an authored fill photo requests a full-width single-product crop', () => {
  const item = { imageVariants: [{url: '/portrait.webp', width: 480, height: 960}], imageFit: 'fill' };
  assert.match(carouselImageSources(item, true, true).sizes, /min\(calc\(74vw/);
  const fill = { ...item, carouselCrop: true };
  assert.match(carouselImageSources(fill, true, true).sizes, /max\(calc\(100vw - 36px\)/);
  assert.match(carouselImageSources(fill, true, false).sizes, /max\(calc\(74vw/);
});
