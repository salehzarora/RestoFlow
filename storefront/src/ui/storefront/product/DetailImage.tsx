import { useEffect, useRef, useState } from 'react';
import type { MenuItem } from '@/source/types';
import { retryVisiblePhoto } from './photoRecovery';

/** Open sheet only. Prefer the original; a failed fallback can recover without closing the sheet. */
export function DetailImage({ item, className, placeholderClassName }: {
  item: MenuItem; className: string; placeholderClassName: string;
}) {
  const [failed, setFailed] = useState<readonly string[]>([]);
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
  return <img key={src} className={className} src={src} alt="" decoding="async"
    width={original ? detail?.width : undefined} height={original ? detail?.height : undefined}
    data-sf-detail-image={original ? 'original' : 'selected'}
    onError={() => setFailed(prior => prior.includes(src) ? prior : [...prior, src])} />;
}
