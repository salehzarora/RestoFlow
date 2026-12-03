/** A failed visible image gets another chance on this page, even when weak Wi-Fi never goes fully offline. */
export function retryVisiblePhoto(element: Element, retry: () => void, initialDelay = 2000) {
  let delay = initialDelay;
  let timer = 0;
  let stopped = false;
  function stop() {
    stopped = true;
    window.clearTimeout(timer);
    window.removeEventListener('online', wake);
    document.removeEventListener('visibilitychange', wake);
    observer?.disconnect();
  }
  function run() {
    window.clearTimeout(timer);
    if (stopped) return;
    if (!element.isConnected) { stop(); return; }
    if (document.hidden || !navigator.onLine) return; // Visibility and online events resume retries.
    const box = element.getBoundingClientRect();
    const visible = box.width > 0 && box.height > 0 && box.bottom > 0 &&
      box.top < innerHeight && box.right > 0 && box.left < innerWidth;
    if (visible) {
      retry();
      delay = Math.min(delay * 2, 60_000);
    } else if (observer) {
      return; // IntersectionObserver will wake this photo when it comes back into view.
    }
    if (!stopped) timer = window.setTimeout(run, delay);
  }
  function wake() { if (!document.hidden && navigator.onLine) run(); }
  // Let a previously offscreen item recover as soon as it comes back into view.
  let seen = false;
  const observer = typeof IntersectionObserver === 'undefined' ? null : new IntersectionObserver(([entry]) => {
    if (seen && entry?.isIntersecting) wake();
    seen = true;
  });
  observer?.observe(element);
  timer = window.setTimeout(run, delay);
  window.addEventListener('online', wake);
  document.addEventListener('visibilitychange', wake);
  return stop;
}

export function watchMenuPhotos(recovered: () => void) {
  const pending = new Map<HTMLImageElement, () => void>();
  let lastNotice = -Infinity;
  function failed(image: HTMLImageElement) {
    if (pending.has(image) || !image.getAttribute('src') || image.hasAttribute('data-sf-detail-image')) return;
    const cancel = retryVisiblePhoto(image, () => {
      if (!image.complete || image.naturalWidth) return;
      // Reassign the real attributes so the browser keeps its responsive choice and HTTP cache key.
      if (image.srcset) image.srcset = image.srcset;
      image.src = image.src;
    });
    if (pending.size === 0) cleanup.observe(document.body, { childList: true, subtree: true });
    pending.set(image, cancel);
  }
  function onError(event: Event) {
    if (event.target instanceof HTMLImageElement) failed(event.target);
  }
  function onLoad(event: Event) {
    const image = event.target;
    if (!(image instanceof HTMLImageElement) || !pending.has(image)) return;
    pending.get(image)?.();
    pending.delete(image);
    if (pending.size === 0) cleanup.disconnect();
    if (performance.now() - lastNotice >= 5000) { lastNotice = performance.now(); recovered(); }
  }
  // React can replace a failed card while its retry is scheduled.
  const cleanup = new MutationObserver(() => {
    for (const [image, cancel] of pending) if (!image.isConnected) { cancel(); pending.delete(image); }
    if (pending.size === 0) cleanup.disconnect();
  });
  document.addEventListener('error', onError, true);
  document.addEventListener('load', onLoad, true);
  for (const image of Array.from(document.images)) {
    if (image.complete && image.naturalWidth === 0) failed(image);
  }
  return () => {
    cleanup.disconnect();
    document.removeEventListener('error', onError, true);
    document.removeEventListener('load', onLoad, true);
    for (const cancel of pending.values()) cancel();
    pending.clear();
  };
}
