'use client';

import { useContext, useEffect, useMemo, useState, useSyncExternalStore } from 'react';
import type { OrderSnapshot } from '@/orders/contract';
import { createOrderController } from '@/orders/controller';
import { LiveOrders } from './LiveOrderProvider';

const EMPTY: OrderSnapshot = Object.freeze({ phase: 'idle', result: null, error: null, canRetry: false, recovered: false });

export function useLiveOrder(origin?: string) {
  const get = useContext(LiveOrders);
  const controller = useMemo(() => origin && get ? get(origin, createOrderController) : null, [origin, get]);
  const snapshot = useSyncExternalStore(controller?.subscribe ?? (() => () => undefined), controller?.getSnapshot ?? (() => EMPTY), () => EMPTY);
  const [checked, setChecked] = useState<typeof controller>(null);
  useEffect(() => {
    if (!controller) return;
    let active = true;
    void controller.recover().then(() => { if (active) setChecked(controller); });
    return () => { active = false; };
  }, [controller]);
  return { controller, snapshot, recoveryReady: checked === controller };
}
