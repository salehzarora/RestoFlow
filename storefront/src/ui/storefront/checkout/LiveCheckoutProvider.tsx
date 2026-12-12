'use client';

import { useEffect } from 'react';
import type { ObserverProps } from '../request/ReceiptObserver';
import { useLiveOrder, useStatusRefresh } from './useLiveOrder';

/** Mounted only while browsing with a recoverable request in this tab. */
export function LiveCheckoutProvider({ origin, onSnapshot }: ObserverProps) {
  const { controller, snapshot, recoveryReady } = useLiveOrder(origin);
  useStatusRefresh(controller, snapshot);
  useEffect(() => {
    if (controller && recoveryReady) onSnapshot(snapshot);
  }, [controller, recoveryReady, snapshot, onSnapshot]);
  return null;
}
