'use client';

import { createContext, useMemo, useRef, type ReactNode } from 'react';
import type { OrderController } from '@/orders/contract';
import { useMemoryCart } from '@/cart/CartMemoryProvider';

type CreateController = (scope: { slug: string; origin: string; settleCart?: (requestId: string, retire: boolean) => void }) => OrderController;
export const LiveOrders = createContext<((origin: string, create: CreateController) => OrderController) | null>(null);
export const PeekLiveOrder = createContext<() => OrderController | null>(() => null);

/** The tenant layout retains identity across routes. Checkout supplies its transport on first use. */
export function LiveOrderProvider({ slug, children }: { slug: string; children: ReactNode }) {
  const held = useRef<{ slug: string; origin: string; controller: OrderController } | null>(null);
  const memory = useMemoryCart();
  if (held.current?.slug !== slug) held.current = null;
  const get = useMemo(() => (origin: string, create: CreateController) => {
    if (held.current?.slug !== slug || held.current.origin !== origin) {
      held.current = { slug, origin, controller: create({ slug, origin, settleCart: memory?.settleSubmission }) };
    }
    return held.current.controller;
  }, [slug, memory]);
  const peek = useMemo(() => () => held.current?.slug === slug ? held.current.controller : null, [slug]);
  return <LiveOrders.Provider value={get}><PeekLiveOrder.Provider value={peek}>{children}</PeekLiveOrder.Provider></LiveOrders.Provider>;
}
