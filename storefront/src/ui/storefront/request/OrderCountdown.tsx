'use client';

import { useEffect, useState } from 'react';
import { useDeliveryCopy } from '../checkout/DeliveryCopy';
import type { Locale } from '@/i18n/locales';
import type { AcceptanceEta } from '@/orders/contract';

/** The POS owns the estimate. Reaching it does not confirm that food is ready. */
export function OrderCountdown({ eta, locale, transit = 0 }: { eta: AcceptanceEta; locale: Locale; transit?: number }) {
  const d = useDeliveryCopy();
  const [now, setNow] = useState<number | null>(null);
  const readyAt = Date.parse(eta.ready_at) + transit * 60_000;
  useEffect(() => {
    let timer: number;
    const update = () => {
      window.clearTimeout(timer);
      const current = Date.now();
      setNow(current);
      const remaining = readyAt - current;
      if (remaining > 0) timer = window.setTimeout(update, remaining % 60_000 || 60_000);
    };
    update();
    document.addEventListener('visibilitychange', update);
    return () => { window.clearTimeout(timer); document.removeEventListener('visibilitychange', update); };
  }, [readyAt]);
  if (now === null) return null;
  const minutes = Math.min(eta.preparation_minutes + transit, Math.ceil((readyAt - now) / 60_000));
  return <span data-sf-order-remaining="">{minutes > 0
    ? d.remaining.replace('{minutes}', new Intl.NumberFormat(locale).format(minutes))
    : transit ? d.reached : d.pickupReached}</span>;
}
