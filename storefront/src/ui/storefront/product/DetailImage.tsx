import { createContext, useContext, useEffect, useRef, useState, type RefCallback } from 'react';
import type { MenuItem } from '@/source/types';
import { retryVisiblePhoto } from './photoRecovery';

// Only browsing routes load the cutout measurement code.
export const MenuPhotoFit = createContext<RefCallback<HTMLImageElement> | undefined>(undefined);

/** Open sheet only. Prefer the original; a failed fallback can recover without closing the sheet. */
export function DetailImage({ item, className, placeholderClassName }: {
  item: MenuItem; className: string; placeholderClassName: string;
}) {
  const [failed, setFailed] = useState<readonly string[]>([]);
  const [plain, setPlain] = useState(false);
  const fit = useContext(MenuPhotoFit);
  const placeholder = useRef<HTMLSpanElement>(null);
  const delay = useRef(2000);
  const detail = item.detailImage;
  const src = [detail?.url, item.image].find(url => url && !failed.includes(url));
  useEffect(() => {
    if (src || !placeholder.current || (!detail?.url && !item.image)) return;
    return retryVisiblePhoto(placeholder.current, () => {
      delay.current = Math.min(delay.current * 2, 60_000);
      setFailed([]);
    }, delay.current);
  }, [src, detail?.url, item.image]);

  if (!src) return <span ref={placeholder} className={placeholderClassName} aria-hidden="true" data-sf-detail-image="placeholder">{item.name.trim().slice(0, 1)}</span>;
  const original = src === detail?.url;
  const measure = !original && !plain && !item.carouselCrop && fit && src.includes('/storage/v1/object/public/storefront-media/');
  return <img key={src + plain} ref={measure ? fit : undefined} className={className}
    crossOrigin={measure ? 'anonymous' : undefined} src={src} alt="" decoding="async"
    width={original ? detail?.width : undefined} height={original ? detail?.height : undefined}
    data-sf-detail-image={original ? 'original' : 'selected'}
    onError={() => measure ? setPlain(true) : setFailed(prior => prior.includes(src) ? prior : [...prior, src])} />;
}
