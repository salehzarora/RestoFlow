import assert from 'node:assert/strict';
import test from 'node:test';
import { applyGuidedPoint, stampBrush } from '../../web/product-cutout/guided-mask.mjs';

function raster(width, height, pixel) {
  const rgba = new Uint8ClampedArray(width * height * 4);
  const alpha = new Uint8ClampedArray(width * height);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const i = y * width + x;
      const [r, g, b, original, current] = pixel(x, y);
      rgba.set([r, g, b, original], i * 4);
      alpha[i] = current;
    }
  }
  return { width, height, rgba, alpha };
}

test('one click removes the bottle with its enclosed contrasting label, preserving an adjacent meal and matching bottle', () => {
  const input = raster(32, 38, (x, y) => {
    if (x >= 9 && x <= 17 && y >= 9 && y <= 25) {
      return x >= 11 && x <= 14 && y >= 14 && y <= 19
        ? [35, 25, 100, 255, 247] : [239 - (y - 9), 201, 126, 255, 240];
    }
    if (x >= 22 && x <= 28 && y >= 9 && y <= 25) return [235, 201, 126, 255, 235];
    if (y >= 26) return [191, 72, 22, 255, 255];
    return [52, 32, 35, 255, 0];
  });
  const before = structuredClone(input);
  const edited = applyGuidedPoint({ ...input, x: 12, y: 10, mode: 'remove', radius: 10 });
  for (let y = 0; y < input.height; y++) {
    for (let x = 0; x < input.width; x++) {
      const i = y * input.width + x;
      const bottle = x >= 9 && x <= 17 && y >= 9 && y <= 25;
      assert.equal(edited[i], bottle ? 0 : input.alpha[i], 'pixel ' + x + ',' + y);
    }
  }
  assert.deepEqual(input, before);
});

test('removal takes the fading dark outline but preserves a neighbouring opaque surface', () => {
  const input = raster(24, 30, (x, y) => {
    if (y >= 19) return [65, 45, 25, 255, 255];
    if (x >= 10 && x <= 16) return [239, 202, 132, 255, 255];
    if (x >= 7 && x <= 9) return [61, 32, 16, 255, [17, 84, 210][x - 7]];
    return [55, 31, 13, 255, 0];
  });
  const result = applyGuidedPoint({ ...input, mode: 'remove', x: 13, y: 12, radius: 10 });
  for (let x = 7; x <= 16; x++) assert.equal(result[12 * 24 + x], 0);
  assert.equal(result[19 * 24 + 13], 255);
});

test('keeping a missing portion uses the original pixels and a bounded connected neighbourhood', () => {
  const input = raster(53, 27, (x, y) => {
    if (x === 22) return [50, 29, 25, 0, 0];
    if (y >= 9 && y < 15) return [48, 31, 25, x === 16 ? 112 : 255, 0];
    return [102, 80, 45, 255, 0];
  });
  const edit = { ...input, mode: 'keep', x: 15, y: 12, radius: 3 };
  const result = applyGuidedPoint(edit);
  assert.equal(result[12 * input.width + 16], 112);
  assert.equal(result[12 * input.width + 8], 255);
  assert.equal(result[12 * input.width + 5], 0); // beyond search radius
  assert.equal(result[12 * input.width + 23], 0); // across transparent gap
  assert.equal(result[8 * input.width + 15], 0); // across RGB edge
  assert.deepEqual(applyGuidedPoint(edit), result);
});

test('clicking a soft rim restores it without making a similar dark shadow beneath it opaque', () => {
  const input = raster(36, 46, (_x, y) => [32, 14, 10, 255, y < 23 ? 255 : y === 23 ? 80 : 0]);
  const result = applyGuidedPoint({ ...input, x: 18, y: 23, mode: 'keep', radius: 8 });
  assert.equal(result[23 * 36 + 18], 255);
  assert.equal(result[24 * 36 + 18], 255);
  assert.equal(result[28 * 36 + 18], 0);
});

test('a large enclosed plate centre stays intact, as does an open dark area', () => {
  const input = raster(45, 45, (x, y) => {
    const rim = (x === 4 || x === 40 || y === 4 || y === 40) && x >= 4 && x <= 40 && y >= 4 && y <= 40;
    return rim ? [35, 15, 15, 255, 255] : [190, 100, 40, 255, 240];
  });
  const result = applyGuidedPoint({ ...input, x: 12, y: 4, mode: 'remove', radius: 20 });
  assert.equal(result[40 * 45 + 35], 0);
  assert.equal(result[12 * 45 + 12], 240);
  assert.equal(result[0], 240);
});

test('manual brushes apply only within their footprint and never recreate transparent source pixels', () => {
  const input = raster(16, 16, (x, y) => [44, 66, 99, x === 0 && y === 0 ? 0 : 120, 0]);
  const restore = { ...input, x: 1, y: 1, mode: 'restore', radius: 2 };
  const kept = applyGuidedPoint(restore);
  assert.equal(kept[0], 0);
  assert.equal(kept[17], 120);
  assert.equal(kept[1 * 16 + 3], 60); // antialiased perimeter
  assert.equal(kept[15], 0);
  const original = kept.slice();
  const erased = applyGuidedPoint({ ...restore, alpha: kept, mode: 'erase' });
  assert.equal(erased[17], 0);
  assert.deepEqual(kept, original);
  assert.equal(stampBrush({ ...restore, alpha: kept, mode: 'erase' }), kept);
  assert.deepEqual(kept, erased);
  assert.throws(() => stampBrush({ ...restore, mode: 'remove' }), RangeError);
});

test('raster limits, point bounds, modes, and edge coordinates are checked before work', () => {
  const input = { ...raster(2, 3, () => [0, 0, 0, 255, 230]), mode: 'remove', radius: 10, x: 1.9, y: 2.9 };
  assert.deepEqual(Array.from(applyGuidedPoint(input)), [0, 0, 0, 0, 0, 0]);
  for (const patch of [{ width: 1601 }, { height: -1 }, { rgba: new Uint8Array(6) },
    { alpha: new Float64Array(6) }, { x: -1 }, { y: 3 }, { x: NaN }, { radius: 0 }, { radius: Infinity }, { mode: 'other' }]) {
    assert.throws(() => applyGuidedPoint({ ...input, ...patch }), RangeError);
  }
});
