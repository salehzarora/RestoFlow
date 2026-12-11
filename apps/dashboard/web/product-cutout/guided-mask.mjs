import { LIMITS } from './limits.mjs';

const modes = new Set(['keep', 'remove', 'restore', 'erase']);
const maxSmartReach = 320;

function byteRaster(value, length) {
  return (value instanceof Uint8Array || value instanceof Uint8ClampedArray)
    && value.length === length;
}

// Max-channel weighting prevents a sharp hue change with similar brightness
// (such as a red packet against a dark plate) from becoming an easy route.
function colorDistance(rgba, a, b) {
  const red = Math.abs(rgba[a] - rgba[b]);
  const green = Math.abs(rgba[a + 1] - rgba[b + 1]);
  const blue = Math.abs(rgba[a + 2] - rgba[b + 2]);
  return (red + 2 * green + blue + 2 * Math.max(red, green, blue)) / 6;
}

function paintBrush({ rgba, width, height, x, y, radius, mode }, result) {
  const reach = Math.min(radius, Math.max(width, height)) + 0.5;
  const right = Math.min(width - 1, Math.ceil(x + reach));
  const bottom = Math.min(height - 1, Math.ceil(y + reach));
  for (let row = Math.max(0, Math.floor(y - reach)); row <= bottom; row++) {
    for (let col = Math.max(0, Math.floor(x - reach)); col <= right; col++) {
      const weight = Math.min(1, reach - Math.hypot(col - x, row - y));
      if (weight <= 0) continue;
      const i = row * width + col;
      const target = mode === 'restore' ? rgba[i * 4 + 3] : 0;
      result[i] = Math.round(result[i] + weight * (target - result[i]));
    }
  }
}

// On a soft, partially visible edge, use the model's existing silhouette as
// a second cue: a dark plate and its shadow can have virtually identical RGB.
// A click well outside that silhouette still selects a missing region freely.
function keepSupport(labels, queue, steps, imageIndex, alpha, seedCell, band) {
  const distance = new Uint8Array(labels.length);
  let tail = 0;
  for (let cell = 0; cell < labels.length; cell++) {
    if (labels[cell] === 0 && alpha[imageIndex(cell)] >= 32) {
      distance[cell] = 1;
      queue[tail++] = cell;
    }
  }
  for (let head = 0; head < tail; head++) {
    const cell = queue[head];
    if (distance[cell] > band) continue;
    for (const step of steps) {
      const next = cell + step;
      if (labels[next] !== 0 || distance[next]) continue;
      distance[next] = distance[cell] + 1;
      queue[tail++] = next;
    }
  }
  return distance[seedCell] ? distance : null;
}

// The last few pixels of a segmented object's outline are often too dark for
// a colour match. Include a short *descending* matte transition only when
// it actually reaches transparency, so touching opaque food stays intact.
function removeSoftOutline(labels, queue, steps, imageIndex, alpha, band) {
  let tail = 0;
  for (let i = 0; i < labels.length; i++) {
    if (labels[i] === 1) queue[tail++] = i;
  }
  let head = 0;
  for (let layer = 0; layer < band && head < tail; layer++) {
    const end = tail;
    for (; head < end; head++) {
      const cell = queue[head];
      const level = alpha[imageIndex(cell)];
      for (const step of steps) {
        const next = cell + step;
        if (labels[next] !== 2) continue;
        const value = alpha[imageIndex(next)];
        if (value >= 254 || value >= level) continue;
        labels[next] = 4;
        queue[tail++] = next;
      }
    }
  }
  tail = 0;
  for (let i = 0; i < labels.length; i++) {
    if (labels[i] === 4 && alpha[imageIndex(i)] <= 24) {
      labels[i] = 1;
      queue[tail++] = i;
    }
  }
  for (let i = 0; i < tail; i++) {
    const cell = queue[i];
    const level = alpha[imageIndex(cell)];
    for (const step of steps) {
      const next = cell + step;
      if (labels[next] !== 4 || alpha[imageIndex(next)] <= level) continue;
      labels[next] = 1;
      queue[tail++] = next;
    }
  }
}

function smartRegion({ rgba, width, height, x, y, radius, mode }, result) {
  const reach = Math.min(maxSmartReach, Math.max(2, Math.ceil(3 * radius)));
  const left = Math.max(0, x - reach);
  const top = Math.max(0, y - reach);
  const cols = Math.min(width - left, x + reach - left + 1);
  const rows = Math.min(height - top, y + reach - top + 1);
  // A one-pixel sentinel border permits four-connected traversal without
  // wrapping rows, even when the click lands on an image edge.
  const stride = cols + 2;
  const labels = new Uint8Array((rows + 2) * stride).fill(3);
  const queue = new Int32Array(labels.length);
  const steps = [-1, 1, -stride, stride];
  const imageSteps = [-4, 4, -width * 4, width * 4];
  const seed = (y * width + x) * 4;
  if (!rgba[seed + 3]) return;
  for (let row = 0; row < rows; row++) {
    const dy = row + top - y;
    const span = Math.floor(Math.sqrt(reach * reach - dy * dy));
    const start = Math.max(0, x - span - left);
    const end = Math.min(cols - 1, x + span - left);
    labels.fill(0, (row + 1) * stride + 1 + start, (row + 1) * stride + 2 + end);
  }

  function imageIndex(cell) {
    return (top + Math.floor(cell / stride) - 1) * width + left + cell % stride - 1;
  }

  // Gate both the local transition and overall drift from the click. The
  // second gate keeps a gradual colour ramp from reaching unrelated objects.
  const seedCell = (y - top + 1) * stride + x - left + 1;
  const support = mode === 'keep'
    ? keepSupport(labels, queue, steps, imageIndex, result, seedCell, Math.max(2, Math.ceil(Math.max(width, height) / 320)))
    : null;
  let tail = 1;
  queue[0] = seedCell;
  labels[queue[0]] = 1;
  for (let head = 0; head < tail; head++) {
    const cell = queue[head];
    const current = imageIndex(cell) * 4;
    for (let d = 0; d < steps.length; d++) {
      const next = cell + steps[d];
      if (labels[next] !== 0 || (support && !support[next])) continue;
      const neighbor = current + imageSteps[d];
      if (rgba[neighbor + 3] && colorDistance(rgba, current, neighbor) <= 20
          && colorDistance(rgba, seed, neighbor) <= 82) {
        labels[next] = 1;
        queue[tail++] = next;
      }
    }
  }

  // A logo or reflection enclosed by the selected bottle belongs to it.
  // Keep open components and large holes (e.g. the food inside a plate rim).
  const holeLimit = Math.floor(tail * 0.55);
  for (let cell = stride + 1; cell < labels.length - stride; cell++) {
    if (labels[cell] !== 0) continue;
    let touchesBoundary = false;
    let count = 1;
    queue[0] = cell;
    labels[cell] = 2;
    for (let head = 0; head < count; head++) {
      for (const step of steps) {
        const next = queue[head] + step;
        if (labels[next] === 3) touchesBoundary = true;
        if (labels[next] !== 0) continue;
        labels[next] = 2;
        queue[count++] = next;
      }
    }
    if (!touchesBoundary && count <= holeLimit) {
      for (let i = 0; i < count; i++) labels[queue[i]] = 1;
    }
  }
  if (mode === 'remove') {
    removeSoftOutline(labels, queue, steps, imageIndex, result, Math.max(3, Math.ceil(Math.max(width, height) / 57)));
  }
  for (let i = stride + 1; i < labels.length - stride; i++) {
    if (labels[i] !== 1 || (support && !support[i])) continue;
    const index = imageIndex(i);
    result[index] = mode === 'keep' ? rgba[index * 4 + 3] : 0;
  }
}

function validate(input) {
  const { rgba, width, height, alpha, x, y, mode, radius } = input;
  if (!Number.isInteger(width) || !Number.isInteger(height) || width < 1 || height < 1
      || width > LIMITS.outputSide || height > LIMITS.outputSide
      || !byteRaster(rgba, width * height * 4) || !byteRaster(alpha, width * height)) {
    throw new RangeError('Invalid guided image raster');
  }
  if (!modes.has(mode) || !Number.isFinite(radius) || radius <= 0
      || !Number.isFinite(x) || !Number.isFinite(y) || x < 0 || y < 0 || x >= width || y >= height) {
    throw new RangeError('Invalid guided point');
  }
}

/** Stamp a manual brush directly onto the caller's working alpha buffer. */
export function stampBrush(input) {
  validate(input);
  if (input.mode !== 'restore' && input.mode !== 'erase') throw new RangeError('Invalid brush mode');
  paintBrush(input, input.alpha);
  return input.alpha;
}

/** Apply one edit in original-image coordinates. Alpha is a byte per pixel. */
export function applyGuidedPoint(input) {
  const { alpha, x, y, width, height, mode } = input;
  validate(input);
  const result = new Uint8ClampedArray(alpha);
  if (mode === 'restore' || mode === 'erase') stampBrush({ ...input, alpha: result });
  else smartRegion({ ...input, x: Math.min(width - 1, Math.round(x)), y: Math.min(height - 1, Math.round(y)) }, result);
  return result;
}
