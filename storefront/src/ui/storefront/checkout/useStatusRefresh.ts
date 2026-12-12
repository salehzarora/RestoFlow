'use client';

import { useEffect } from 'react';
import type { OrderController, OrderSnapshot } from '@/orders/contract';

/** Receipt and browse screens only read an unresolved order while visible. */
export function useStatusRefresh(controller: OrderController | null, snapshot: OrderSnapshot) {
  const status = snapshot.result?.status;
  const phase = snapshot.result?.delivery?.phase ?? snapshot.result?.pickup?.phase;
  const inTransit = status === 'accepted' && (phase === 'preparing' || phase === 'ready');
  const interval = phase === 'ready' ? 30_000 : 10_000;
  const refreshable = status === 'pending' || inTransit || (!status && ['unknown', 'not_found', 'unavailable'].includes(snapshot.phase));
  useEffect(() => {
    if (!controller || !refreshable) return;
    const refresh = () => {
      if (navigator.onLine && document.visibilityState === 'visible') void controller.refresh();
    };
    const timer = window.setInterval(refresh, interval);
    document.addEventListener('visibilitychange', refresh);
    window.addEventListener('online', refresh);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener('visibilitychange', refresh);
      window.removeEventListener('online', refresh);
    };
  }, [controller, refreshable, interval]);
}
