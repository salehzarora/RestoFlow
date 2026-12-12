/** Sample the published image once. Keep the original pixels for display. */
function cutoutBounds(image: HTMLImageElement) {
  const size = 128;
  const sample = document.createElement('canvas');
  sample.width = sample.height = size;
  const ctx = sample.getContext('2d');
  if (!ctx) return null;
  let pixels: Uint8ClampedArray;
  try {
    ctx.drawImage(image, 0, 0, size, size);
    pixels = ctx.getImageData(0, 0, size, size).data;
  } catch {
    // Browsers with canvas readback disabled still display the whole photo.
    return null;
  }
  return visibleBounds(pixels, size);
}

export function visibleBounds(rgba: Uint8ClampedArray, size: number) {
  let left = size, top = size, right = 0, bottom = 0;
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      // Ignore faint shadows but include detached ingredients and plate edges.
      if (rgba[(y * size + x) * 4 + 3] < 24) continue;
      left = Math.min(left, x);
      right = Math.max(right, x + 1);
      top = Math.min(top, y);
      bottom = Math.max(bottom, y + 1);
    }
  }
  if (right <= left || bottom <= top || (right - left === size && bottom - top === size)) return null;
  return {
    width: (right - left) / size, height: (bottom - top) / size,
    x: (left + right) / (2 * size), y: (top + bottom) / (2 * size),
  };
}

/** CSS contains the entire file first. Enlarge only the visible subject inside that slot. */
export function fitCutout(bounds: NonNullable<ReturnType<typeof visibleBounds>>, aspect: number, width: number, height: number) {
  const painted = Math.min(width, height * aspect);
  const zoom = Math.min(3, width * .84 / (painted * bounds.width), height * .95 / (painted / aspect * bounds.height));
  if (zoom < 1.04) return null;
  const sourceWidth = painted * zoom;
  return { sourceWidth, zoom, x: (.5 - bounds.x) * sourceWidth, y: (.5 - bounds.y) * sourceWidth / aspect };
}

/** Called on mount for a single photo. The carousel and sheet have independent slots. */
export function observeCutout(image: HTMLImageElement | null, onWidth?: (width?: number) => void) {
  if (!image) return;
  let observer: ResizeObserver | undefined;
  const ready = () => {
    const bounds = cutoutBounds(image);
    if (!bounds) return;
    const aspect = image.naturalWidth / image.naturalHeight;
    const resize = () => {
      if (!image.clientWidth || !image.clientHeight) return;
      const fit = fitCutout(bounds, aspect, image.clientWidth, image.clientHeight);
      image.style.transform = fit ? `translate(${fit.x}px,${fit.y}px) scale(${fit.zoom})` : '';
      onWidth?.(fit?.sourceWidth);
    };
    resize();
    observer = new ResizeObserver(resize);
    observer.observe(image);
  };
  if (image.complete && image.naturalWidth) ready();
  else image.addEventListener('load', ready, { once: true });
  return () => { observer?.disconnect(); image.removeEventListener('load', ready); };
}
