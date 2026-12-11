import { LIMITS } from './limits.mjs';
import { applyGuidedPoint, stampBrush } from './guided-mask.mjs';
import { vendorPath } from './assets.mjs';

const translations = {
  ar: {
    title: 'عدّل القص', original: 'الصورة الأصلية', result: 'نتيجة القص', remove: 'إزالة', keep: 'إبقاء',
    erase: 'ممحاة', restore: 'فرشاة استعادة', size: 'حجم الأداة', undo: 'تراجع', cancel: 'إلغاء',
    apply: 'اعتماد المعاينة', light: 'فاتحة', dark: 'داكنة', background: 'خلفية النتيجة', zoom: 'تكبير',
    pointHint: 'اضغط داخل الجزء المطلوب في أيّ من الصورتين. استخدم الأصل لتحديد حافة اختفت من النتيجة.',
    brushHint: 'اسحب على الصورة لتعديل الحافة بدقة. يمكنك تغيير حجم الفرشاة.',
    keyboard: 'بالأسهم تحرّك داخل الصورة، ثم اضغط مفتاح الإدخال لتطبيق الأداة.',
    unchanged: 'لم تتغير المنطقة. جرّب نقطة قريبة أو استخدم الفرشاة.',
    changed: 'تم تحديث المعاينة.', undone: 'تم التراجع عن آخر تعديل.',
    tooLarge: 'الصورة المعدّلة أكبر من حد الحفظ (5 ميبيبايت). جرّب صورة أصلية أصغر.',
    error: 'تعذّر تطبيق التعديل. يمكنك إعادة المحاولة أو إلغاء التعديل.',
  },
  he: {
    title: 'עריכת החיתוך', original: 'התמונה המקורית', result: 'תוצאת החיתוך', remove: 'הסרה', keep: 'שמירה',
    erase: 'מחק', restore: 'מברשת שחזור', size: 'גודל הכלי', undo: 'ביטול פעולה', cancel: 'ביטול',
    apply: 'אישור התצוגה המקדימה', light: 'בהיר', dark: 'כהה', background: 'רקע התצוגה', zoom: 'הגדלה',
    pointHint: 'לחצו בתוך האזור הרצוי באחת התמונות. אפשר לבחור במקור קצה שנעלם מהתוצאה.',
    brushHint: 'גררו על התמונה כדי לדייק בקצוות. אפשר לשנות את גודל המברשת.',
    keyboard: 'זוזו בעזרת החצים ולחצו Enter להפעלת הכלי.',
    unchanged: 'האזור לא השתנה. נסו נקודה סמוכה או השתמשו במברשת.',
    changed: 'התצוגה המקדימה עודכנה.', undone: 'הפעולה האחרונה בוטלה.',
    tooLarge: 'התמונה הערוכה גדולה ממגבלת השמירה (5 MiB). נסו מקור קטן יותר.',
    error: 'לא ניתן היה להשלים את העריכה. אפשר לנסות שוב או לבטל.',
  },
  en: {
    title: 'Edit cutout', original: 'Original photo', result: 'Cutout preview', remove: 'Remove', keep: 'Keep',
    erase: 'Eraser', restore: 'Restore brush', size: 'Tool size', undo: 'Undo', cancel: 'Cancel',
    apply: 'Use preview', light: 'Light', dark: 'Dark', background: 'Preview background', zoom: 'Zoom',
    pointHint: 'Click inside the part you want to change in either image. Use the original to select an edge missing from the preview.',
    brushHint: 'Drag over an edge to refine it. Adjust the brush size for finer detail.',
    keyboard: 'Use the arrow keys to move across the image and Enter to apply the tool.',
    unchanged: 'No visible change. Try a nearby point or use a brush.',
    changed: 'Preview updated.', undone: 'Last edit undone.',
    tooLarge: 'The edited image exceeds the 5 MiB limit. Try a smaller original.',
    error: 'Could not complete the edit. Try again or cancel.',
  },
};

const node = (tag, className, label) => {
  const element = document.createElement(tag);
  if (className) element.className = className;
  if (label) element.textContent = label;
  return element;
};
function button(label, action, className) {
  const element = node('button', className, label);
  element.type = 'button';
  element.addEventListener('click', action);
  return element;
}
function canvasOf(width, height) {
  const canvas = node('canvas');
  canvas.width = width;
  canvas.height = height;
  return canvas;
}
function raster(bitmap, width, height) {
  const canvas = canvasOf(width, height);
  const ctx = canvas.getContext('2d', { willReadFrequently: true });
  ctx.drawImage(bitmap, 0, 0, width, height);
  return ctx.getImageData(0, 0, width, height);
}

let stylesheet;
function loadStyle() {
  if (stylesheet) return stylesheet;
  stylesheet = new Promise((resolve, reject) => {
    const link = node('link');
    link.rel = 'stylesheet';
    link.href = new URL('./guided-editor.css', import.meta.url).href;
    link.onload = resolve;
    link.onerror = () => { link.remove(); stylesheet = undefined; reject(new Error('Editor style unavailable')); };
    document.head.append(link);
  });
  return stylesheet;
}
async function decode(bytes) {
  if (!bytes?.length || bytes.length > LIMITS.maxInputBytes) throw new Error('Invalid product image size');
  const vendor = new URL(vendorPath, import.meta.url);
  const { sniffSource } = await import(new URL('sniff.mjs', vendor).href);
  const info = sniffSource(bytes, LIMITS);
  let safe = bytes;
  if (info.type === 'png') {
    const { pngRawSize, sanitizePng } = await import(new URL('pngbound.mjs', vendor).href);
    if (pngRawSize(info.width, info.height, info.bitDepth, info.colorType, info.interlace) > LIMITS.pngMaxRawBytes) {
      throw new Error('Image exceeds memory limit');
    }
    safe = await sanitizePng(bytes);
  }
  return createImageBitmap(new Blob([safe]), { imageOrientation: 'from-image' });
}

// Only resample the change in opacity. Untouched pixels keep their full-resolution
// candidate colour and alpha; restored pixels take their colour/opacity from the source.
async function encode(source, candidate, workingSource, baseline, alpha) {
  const { width, height } = workingSource;
  const changes = new ImageData(width, height);
  for (let i = 0; i < alpha.length; i++) {
    const delta = alpha[i] - baseline[i];
    if (delta > 0) changes.data[4 * i] = 255 * delta / Math.max(1, workingSource.data[4 * i + 3] - baseline[i]);
    if (delta < 0) changes.data[4 * i + 1] = -255 * delta / baseline[i];
    changes.data[4 * i + 3] = 255;
  }
  const small = canvasOf(width, height);
  small.getContext('2d').putImageData(changes, 0, 0);
  const outWidth = candidate.width, outHeight = candidate.height;
  const canvas = canvasOf(outWidth, outHeight);
  const out = canvas.getContext('2d', { willReadFrequently: true });
  out.drawImage(candidate, 0, 0);
  // Keep full-resolution output without holding three full-size RGBA copies on a tablet.
  const bandHeight = Math.min(outHeight, 128);
  const band = canvasOf(outWidth, bandHeight).getContext('2d', { willReadFrequently: true });
  for (let top = 0; top < outHeight; top += bandHeight) {
    const rows = Math.min(bandHeight, outHeight - top);
    band.drawImage(small, 0, -top, outWidth, outHeight);
    const change = band.getImageData(0, 0, outWidth, rows).data;
    band.clearRect(0, 0, outWidth, bandHeight);
    band.drawImage(source, 0, -top, outWidth, outHeight);
    const original = band.getImageData(0, 0, outWidth, rows).data;
    const output = out.getImageData(0, top, outWidth, rows);
    const pixels = output.data;
    for (let j = 0; j < pixels.length; j += 4) {
      const keep = change[j], erase = change[j + 1];
      if (!keep && !erase) continue;
      if (keep) {
        pixels[j] = original[j]; pixels[j + 1] = original[j + 1]; pixels[j + 2] = original[j + 2];
      }
      const opacity = pixels[j + 3];
      pixels[j + 3] = Math.min(original[j + 3], opacity + (keep * (original[j + 3] - opacity) - erase * opacity) / 255);
    }
    out.putImageData(output, 0, top);
  }
  const blob = await new Promise(resolve => canvas.toBlob(resolve, 'image/png'));
  if (!blob) throw new Error('Encoding failed');
  if (blob.size > LIMITS.maxOutputBytes) throw new RangeError('Output exceeds limit');
  return new Uint8Array(await blob.arrayBuffer());
}

function openEditor(source, candidate, lang, signal) {
  const t = translations[lang];
  // Keep pointer gestures responsive and undo bounded, including transparent
  // originals which may reach the larger input limits. Export uses candidate dimensions.
  const scale = Math.min(1, 960 / Math.max(candidate.width, candidate.height));
  const width = Math.max(1, Math.round(candidate.width * scale));
  const height = Math.max(1, Math.round(candidate.height * scale));
  const original = raster(source, width, height);
  const initial = raster(candidate, width, height);
  const baseline = new Uint8ClampedArray(width * height);
  for (let i = 0; i < baseline.length; i++) baseline[i] = initial.data[4 * i + 3];
  let alpha = baseline.slice();
  const output = new ImageData(width, height);
  const undoStack = [];
  const shortSide = Math.min(width, height);
  const radii = { remove: 0.106, keep: 0.05, restore: 0.022, erase: 0.022 };
  for (const key of Object.keys(radii)) radii[key] = Math.max(1, Math.round(shortSide * radii[key]));
  let mode = 'remove', gesture, encoding = false, frame = null;
  const brushMode = () => mode === 'erase' || mode === 'restore';
  const dialog = node('dialog', 'bb-cut');
  dialog.lang = lang;
  dialog.dir = lang === 'en' ? 'ltr' : 'rtl';
  dialog.setAttribute('aria-label', t.title);
  const head = node('header', 'bb-cut-head');
  const title = node('h2', '', t.title);
  const dismiss = button('×', () => dialog.close(), 'bb-cut-close');
  dismiss.setAttribute('aria-label', t.cancel);
  head.append(title, dismiss);

  const toolbar = node('div', 'bb-cut-tools');
  const modes = new Map();
  const toolSymbols = { remove: '−', keep: '+', erase: '◇', restore: '✎' };
  for (const key of ['remove', 'keep', 'restore', 'erase']) {
    const control = button(t[key], () => {
      radii[mode] = Number(size.value);
      mode = key;
      size.value = radii[mode];
      syncControls();
    });
    const icon = node('span', 'bb-cut-symbol', toolSymbols[key]);
    icon.setAttribute('aria-hidden', 'true');
    control.prepend(icon);
    modes.set(key, control);
    toolbar.append(control);
  }
  const undo = button(t.undo, () => {
    if (encoding || gesture || !undoStack.length) return;
    alpha = undoStack.pop();
    render();
    message.textContent = t.undone;
    syncControls();
  }, 'bb-cut-undo');
  toolbar.append(undo);
  const adjustments = node('div', 'bb-cut-adjust');
  const sizeLabel = node('label', 'bb-cut-size', t.size);
  const size = node('input');
  size.type = 'range'; size.min = '1'; size.max = String(Math.max(2, Math.round(shortSide * 0.25)));
  size.value = radii.remove;
  sizeLabel.append(size);
  const backgrounds = node('div', 'bb-cut-background');
  backgrounds.setAttribute('role', 'group'); backgrounds.setAttribute('aria-label', t.background);
  const swatches = {};
  function setBackground(value) {
    dialog.dataset.background = value;
    for (const key of Object.keys(swatches)) swatches[key].setAttribute('aria-pressed', String(key === value));
  }
  for (const key of ['dark', 'light']) {
    const swatch = button(t[key], () => setBackground(key));
    swatches[key] = swatch;
    backgrounds.append(swatch);
  }
  setBackground('dark');
  const zoomLabel = node('label', 'bb-cut-size', t.zoom);
  const zoom = node('select');
  for (const level of [1, 2, 3]) {
    const option = node('option', '', level + '×');
    option.value = level; zoom.append(option);
  }
  zoomLabel.append(zoom);
  adjustments.append(sizeLabel, zoomLabel, backgrounds);
  const hint = node('p', 'bb-cut-hint');
  const panels = node('div', 'bb-cut-panels');
  const viewButtons = node('div', 'bb-cut-tabs');
  const tabs = {};
  const images = {};
  const stages = {};
  const cursor = { x: Math.floor(width / 2), y: Math.floor(height / 2) };
  function setView(view) {
    dialog.dataset.view = view;
    for (const key of Object.keys(tabs)) tabs[key].setAttribute('aria-pressed', String(view === key));
  }
  for (const key of ['original', 'result']) {
    const tab = button(t[key], () => setView(key));
    tabs[key] = tab; viewButtons.append(tab);
    const panel = node('figure', 'bb-cut-panel bb-cut-' + key);
    const caption = node('figcaption', '', t[key]);
    const stage = node('div', 'bb-cut-stage');
    const frame = node('div', 'bb-cut-frame');
    const canvas = canvasOf(width, height);
    canvas.tabIndex = 0;
    canvas.setAttribute('aria-label', t[key] + '. ' + t.keyboard);
    images[key] = canvas;
    stages[key] = stage;
    frame.append(canvas); stage.append(frame); panel.append(caption, stage); panels.append(panel);
  }
  // Size the actual bitmap element, never its letterbox, so taps stay in the
  // same source coordinate system while zooming, scrolling and switching tabs.
  function fit(key) {
    const stage = stages[key];
    if (!stage.clientWidth || !stage.clientHeight) return;
    const ratio = Number(zoom.value) * Math.min((stage.offsetWidth - 2) / width, (stage.offsetHeight - 2) / height);
    images[key].style.width = width * ratio + 'px';
    images[key].style.height = height * ratio + 'px';
  }
  const resize = new ResizeObserver(() => { fit('original'); fit('result'); });
  for (const stage of Object.values(stages)) resize.observe(stage);
  zoom.addEventListener('change', () => {
    for (const key of Object.keys(stages)) {
      fit(key);
      const stage = stages[key];
      stage.scrollLeft = (stage.scrollWidth - stage.clientWidth) / 2;
      stage.scrollTop = (stage.scrollHeight - stage.clientHeight) / 2;
    }
  });
  setView('result');
  const footer = node('footer', 'bb-cut-footer');
  const message = node('span', 'bb-cut-status');
  message.setAttribute('role', 'status');
  const cancel = button(t.cancel, () => dialog.close());
  let result = null;
  const apply = button(t.apply, async () => {
    if (encoding || gesture || apply.disabled) return;
    encoding = true; syncControls();
    try {
      const bytes = await encode(source, candidate, original, baseline, alpha);
      if (dialog.open && !signal.aborted) { result = bytes; dialog.close(); }
    } catch (error) {
      message.textContent = error instanceof RangeError ? t.tooLarge : t.error;
    } finally {
      encoding = false; syncControls();
    }
  }, 'bb-cut-primary');
  footer.append(message, cancel, apply);
  dialog.append(head, toolbar, adjustments, hint, viewButtons, panels, footer);
  function syncControls() {
    for (const [key, control] of modes) {
      control.setAttribute('aria-pressed', String(key === mode));
      control.disabled = encoding;
    }
    size.disabled = encoding;
    dialog.dataset.brush = String(brushMode());
    undo.disabled = encoding || !undoStack.length;
    apply.disabled = encoding || !alpha.some((a, i) => a !== baseline[i]);
    hint.textContent = brushMode() ? t.brushHint : t.pointHint;
  }
  function render() {
    for (let i = 0; i < alpha.length; i++) {
      const j = 4 * i;
      const pixels = alpha[i] > baseline[i] ? original.data : initial.data;
      output.data[j] = pixels[j]; output.data[j + 1] = pixels[j + 1]; output.data[j + 2] = pixels[j + 2];
      output.data[j + 3] = Math.min(alpha[i], original.data[j + 3]);
    }
    images.result.getContext('2d').putImageData(output, 0, 0);
  }
  function scheduleRender() {
    if (frame === null) frame = requestAnimationFrame(() => { frame = null; render(); });
  }
  function finish(before) {
    if (alpha.some((a, i) => a !== before[i])) {
      undoStack.push(before);
      if (undoStack.length > 16) undoStack.shift();
      message.textContent = t.changed;
    } else message.textContent = t.unchanged;
    syncControls(); scheduleRender();
  }
  function params(point) {
    return { rgba: original.data, width, height, alpha, ...point, mode, radius: Number(size.value) };
  }
  function pointAt(canvas, event) {
    const rect = canvas.getBoundingClientRect();
    return {
      x: Math.min(width - 1, Math.max(0, Math.floor((event.clientX - rect.left) * width / rect.width))),
      y: Math.min(height - 1, Math.max(0, Math.floor((event.clientY - rect.top) * height / rect.height))),
    };
  }
  function smart(point) {
    const before = alpha;
    alpha = applyGuidedPoint(params(point));
    finish(before);
  }
  function moveBrush(point) {
    const from = gesture.last;
    const n = Math.max(1, Math.ceil(Math.hypot(point.x - from.x, point.y - from.y) / Math.max(1, Number(size.value) / 2)));
    for (let i = 1; i <= n; i++) {
      stampBrush(params({ x: Math.round(from.x + (point.x - from.x) * i / n), y: Math.round(from.y + (point.y - from.y) * i / n) }));
    }
    gesture.last = point;
    scheduleRender();
  }
  for (const canvas of Object.values(images)) {
    let tap;
    canvas.addEventListener('pointerdown', e => {
      if (encoding || gesture || e.button !== 0 || !e.isPrimary) return;
      const point = pointAt(canvas, e);
      if (!brushMode()) {
        if (e.pointerType === 'mouse') e.preventDefault();
        tap = { id: e.pointerId, x: e.clientX, y: e.clientY };
        return;
      }
      e.preventDefault();
      canvas.setPointerCapture(e.pointerId);
      gesture = { id: e.pointerId, before: alpha.slice(), last: point };
      moveBrush(point);
    });
    canvas.addEventListener('pointermove', e => {
      if (gesture?.id === e.pointerId) moveBrush(pointAt(canvas, e));
      if (tap?.id === e.pointerId && Math.hypot(e.clientX - tap.x, e.clientY - tap.y) > 6) tap = undefined;
    });
    canvas.addEventListener('pointerup', e => {
      if (tap?.id === e.pointerId) {
        tap = undefined;
        if (!encoding && !brushMode()) smart(pointAt(canvas, e));
        return;
      }
      if (gesture?.id !== e.pointerId) return;
      moveBrush(pointAt(canvas, e));
      const before = gesture.before; gesture = undefined;
      finish(before);
    });
    canvas.addEventListener('pointercancel', () => { tap = undefined; });
    canvas.addEventListener('pointerleave', () => { tap = undefined; });
    canvas.addEventListener('lostpointercapture', () => {
      if (gesture) { alpha = gesture.before; gesture = undefined; scheduleRender(); syncControls(); }
    });
    // Keyboard selection is represented by a crosshair on the focused canvas.
    const ctx = canvas.getContext('2d');
    function crosshair() {
      if (canvas === images.original) ctx.putImageData(original, 0, 0);
      else render();
      ctx.save(); ctx.lineWidth = 3; ctx.strokeStyle = '#111';
      ctx.beginPath(); ctx.moveTo(cursor.x - 7, cursor.y); ctx.lineTo(cursor.x + 7, cursor.y);
      ctx.moveTo(cursor.x, cursor.y - 7); ctx.lineTo(cursor.x, cursor.y + 7); ctx.stroke();
      ctx.lineWidth = 1; ctx.strokeStyle = '#fff'; ctx.stroke(); ctx.restore();
    }
    canvas.addEventListener('keydown', e => {
      if (encoding || gesture) return;
      const step = e.shiftKey ? 10 : 1;
      switch (e.key) {
        case 'ArrowLeft': cursor.x = Math.max(0, cursor.x - step); break;
        case 'ArrowRight': cursor.x = Math.min(width - 1, cursor.x + step); break;
        case 'ArrowUp': cursor.y = Math.max(0, cursor.y - step); break;
        case 'ArrowDown': cursor.y = Math.min(height - 1, cursor.y + step); break;
        case 'Enter': case ' ': smart(cursor); break;
        default: return;
      }
      e.preventDefault(); crosshair();
    });
    canvas.addEventListener('focus', crosshair);
    canvas.addEventListener('blur', () => canvas === images.original ? ctx.putImageData(original, 0, 0) : render());
  }
  images.original.getContext('2d').putImageData(original, 0, 0);
  render(); syncControls();
  const previousFocus = document.activeElement;
  return new Promise((resolve, reject) => {
    const abort = () => dialog.close();
    const cleanup = () => {
      signal.removeEventListener('abort', abort);
      resize.disconnect();
      if (frame !== null) cancelAnimationFrame(frame);
      dialog.remove();
      if (previousFocus?.isConnected) previousFocus.focus({ preventScroll: true });
    };
    dialog.addEventListener('close', () => { cleanup(); resolve(signal.aborted ? null : result); }, { once: true });
    document.body.append(dialog);
    try {
      dialog.showModal();
      modes.get(mode).focus({ preventScroll: true });
      signal.addEventListener('abort', abort, { once: true });
      if (signal.aborted) abort();
    } catch (error) { cleanup(); reject(error); }
  });
}

export async function editProductCutout(original, candidate, locale, signal) {
  let source, cutout;
  try {
    await loadStyle();
    if (signal.aborted) return null;
    source = await decode(original);
    if (signal.aborted) return null;
    cutout = await decode(candidate);
    if (signal.aborted) return null;
    const expectedHeight = source.height * cutout.width / source.width;
    const expectedWidth = source.width * cutout.height / source.height;
    if (Math.min(Math.abs(cutout.height - expectedHeight), Math.abs(cutout.width - expectedWidth)) > 1) throw new Error('Incompatible image dimensions');
    return await openEditor(source, cutout, Object.hasOwn(translations, locale) ? locale : 'en', signal);
  } finally { source?.close(); cutout?.close(); }
}
