'use client';

import { createContext, useMemo, useRef, type ReactNode } from 'react';
import type { OrderController } from '@/orders/contract';

type CreateController = (scope: { slug: string; origin: string }) => OrderController;
export const LiveOrders = createContext<((origin: string, create: CreateController) => OrderController) | null>(null);

/** The tenant layout retains identity across routes. Checkout supplies its transport on first use. */
export function LiveOrderProvider({ slug, children }: { slug: string; children: ReactNode }) {
  const held = useRef<{ slug: string; origin: string; controller: OrderController } | null>(null);
  if (held.current?.slug !== slug) held.current = null;
  const get = useMemo(() => (origin: string, create: CreateController) => {
    if (held.current?.slug !== slug || held.current.origin !== origin) {
      held.current = { slug, origin, controller: create({ slug, origin }) };
    }
    return held.current.controller;
  }, [slug]);
  return <LiveOrders.Provider value={get}>{children}</LiveOrders.Provider>;
}
