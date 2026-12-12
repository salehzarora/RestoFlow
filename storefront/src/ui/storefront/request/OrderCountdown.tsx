'use client';

import { useEffect, useState } from 'react';
import type { Locale } from '@/i18n/locales';
import type { AcceptanceEta } from '@/orders/contract';

const labels = {
  ar: ['متبقي حوالي {minutes} د', 'حلّ موعد الاستلام التقديري'],
  he: ['נותרו כ־{minutes} דקות', 'הגיע זמן האיסוף המשוער'],
  en: ['About {minutes} min left', 'Estimated pickup time reached'],
} as const;

/** The POS owns the estimate. Reaching it does not confirm that food is ready. */
export function OrderCountdown({ eta, locale }: { eta: AcceptanceEta; locale: Locale }) {
  const [now, setNow] = useState<number | null>(null);
  const readyAt = Date.parse(eta.ready_at);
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
  const minutes = Math.min(eta.preparation_minutes, Math.ceil((readyAt - now) / 60_000));
  const [remaining, reached] = labels[locale];
  return <span data-sf-order-remaining="">{minutes > 0
    ? remaining.replace('{minutes}', new Intl.NumberFormat(locale).format(minutes))
    : reached}</span>;
}
