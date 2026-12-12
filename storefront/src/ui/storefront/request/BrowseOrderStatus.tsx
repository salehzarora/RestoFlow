'use client';

import { Component, Suspense, useContext, useEffect, useState, useSyncExternalStore, type ReactNode } from 'react';
import type { OrderController, OrderSnapshot } from '@/orders/contract';
import { browserRecoveryStorage, readRecovery } from '@/orders/recovery';
import { PeekLiveOrder } from '../checkout/LiveOrderProvider';
import { ReceiptObserver } from './ReceiptObserver';
import { useStatusRefresh } from '../checkout/useStatusRefresh';

/** A first-time menu visitor never loads checkout or polls the restaurant. */
export function BrowseOrderStatus({ slug, origin, children, fallback }: {
  slug: string;
  origin?: string;
  children: (snapshot: OrderSnapshot | null) => ReactNode;
  fallback: ReactNode;
}) {
  const peek = useContext(PeekLiveOrder);
  const [receipt, setReceipt] = useState<{ slug: string; id: string } | null>(null);
  useEffect(() => {
    let expiry: number | undefined;
    const check = () => {
      window.clearTimeout(expiry);
      const saved = readRecovery(browserRecoveryStorage(), slug);
      if (saved.kind === 'record') {
        setReceipt({ slug, id: saved.record.request_id });
        expiry = window.setTimeout(check, Math.max(1, saved.record.expires_at - Date.now()));
      } else setReceipt(null);
    };
    check();
    window.addEventListener('pageshow', check);
    return () => { window.clearTimeout(expiry); window.removeEventListener('pageshow', check); };
  }, [slug]);
  if (receipt?.slug !== slug || !origin) return fallback;
  const cached = peek();
  if (cached?.getSnapshot().result?.request_id === receipt.id) {
    return <KnownOrder controller={cached}>{children}</KnownOrder>;
  }
  return <RecoveredOrder key={receipt.id} origin={origin}>{children}</RecoveredOrder>;
}

function KnownOrder({ controller, children }: {
  controller: OrderController;
  children: (snapshot: OrderSnapshot) => ReactNode;
}) {
  const snapshot = useSyncExternalStore(controller.subscribe, controller.getSnapshot, controller.getSnapshot);
  useStatusRefresh(controller, snapshot);
  return children(snapshot);
}

/** Keep a network failure fetching optional tracking code inside its own subtree. */
class ObserverLoadBoundary extends Component<{ children: ReactNode }, { unavailable: boolean }> {
  state = { unavailable: false };
  static getDerivedStateFromError(error: unknown) {
    if (error instanceof Error && (error.name === 'ChunkLoadError' || /load(?:ing)? chunk|dynamically imported module/i.test(error.message))) {
      return { unavailable: true };
    }
    throw error;
  }
  render() { return this.state.unavailable ? null : this.props.children; }
}

function RecoveredOrder({ origin, children }: {
  origin: string;
  children: (snapshot: OrderSnapshot | null) => ReactNode;
}) {
  const Observer = useContext(ReceiptObserver);
  const [snapshot, setSnapshot] = useState<OrderSnapshot | null>(null);
  const [online, setOnline] = useState(() => navigator.onLine);
  useEffect(() => {
    const update = () => setOnline(navigator.onLine);
    update();
    window.addEventListener('online', update);
    window.addEventListener('offline', update);
    return () => { window.removeEventListener('online', update); window.removeEventListener('offline', update); };
  }, []);
  return <>
    {children(snapshot)}
    {online && Observer && <ObserverLoadBoundary>
      <Suspense fallback={null}><Observer origin={origin} onSnapshot={setSnapshot} /></Suspense>
    </ObserverLoadBoundary>}
  </>;
}
