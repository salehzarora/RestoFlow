'use client';

import dynamic from 'next/dynamic';
import type { ReactNode } from 'react';
import { DeliveryCopy, type DeliveryMessages } from './DeliveryCopy';
import { CheckoutDraftProvider } from './CheckoutDraftProvider';
import { CartMemoryProvider } from '@/cart/CartMemoryProvider';
import { LiveOrderProvider } from './LiveOrderProvider';
import { ReceiptObserver } from '../request/ReceiptObserver';
import { ActiveStatusBoundary } from '../request/ActiveStatusBoundary';
import { ActiveOrderDock } from '../request/ActiveOrderDock';

const LiveProvider = dynamic(() => import('./LiveCheckoutProvider').then((module) => module.LiveCheckoutProvider), { ssr: true });

/** Keep the tenant cart across navigation. Load its private observer on a saved receipt. */
export function CheckoutEntry({ source, slug, children, deliveryCopy }: { source: 'fixture' | 'live'; slug: string; deliveryCopy?: DeliveryMessages; children: ReactNode }) {
  const draft = <CheckoutDraftProvider slug={slug}>{children}</CheckoutDraftProvider>;
  if (source === 'fixture') return draft;
  return (
    <CartMemoryProvider slug={slug}>
      <LiveOrderProvider slug={slug}>
        <ReceiptObserver.Provider value={LiveProvider}>
          <DeliveryCopy.Provider value={deliveryCopy ?? null}>
            <ActiveStatusBoundary.Provider value={ActiveOrderDock}>{draft}</ActiveStatusBoundary.Provider>
          </DeliveryCopy.Provider>
        </ReceiptObserver.Provider>
      </LiveOrderProvider>
    </CartMemoryProvider>
  );
}
