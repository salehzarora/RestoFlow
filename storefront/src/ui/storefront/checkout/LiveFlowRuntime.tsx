'use client';

import { useCallback, useEffect, useRef, useState } from 'react';
import { readCurrentMenu } from '@/cart/readCurrentMenu';
import type { ReviewedQuote, WebOrder } from '@/orders/contract';
import type { CartState } from '@/source/types';
import { stillReviewed } from '@/cart/currentQuote';
import { StorefrontRuntime } from '../StorefrontRuntime';
import { checkoutOpeningTime } from '../home/hoursCopy';
import { unpackFlowCatalog } from './flowCatalog';
import { LiveFlowBody } from './LiveFlowBody';
import type { FlowProps } from './FlowRuntime';

async function readMenu(slug: string, m: FlowProps['m']) {
  try {
    const result = await readCurrentMenu(slug);
    if (!result) return null;
    const { catalog, ...data } = result;
    const tenant = { ...data.tenant, opensAt: checkoutOpeningTime(data.tenant, m, true) };
    return { ...data, tenant, ...unpackFlowCatalog(catalog) };
  } catch { return null; }
}

export interface MenuCheck {
  phase: 'checking' | 'failed' | 'ready' | 'changed';
  retry: () => void;
  verify: (cart: CartState, order: WebOrder, quote: ReviewedQuote) => Promise<boolean>;
}

/** Keep tracking independent of the menu read, including offline recovery. */
export function LiveFlowRuntime(initial: FlowProps) {
  const { slug, m, screen } = initial;
  const [fresh, setFresh] = useState<Awaited<ReturnType<typeof readMenu>>>(null);
  const [phase, setPhase] = useState<MenuCheck['phase']>('checking');
  const generation = useRef(0);
  const refresh = useCallback(async (...check: Parameters<MenuCheck['verify']> | []) => {
    const id = ++generation.current;
    setPhase('checking');
    const next = await readMenu(slug, m);
    if (id !== generation.current) return false;
    if (!next) { setPhase('failed'); return false; }
    if (check.length && stillReviewed(next, ...check)) {
      setPhase('ready');
      return true;
    }
    setFresh(next);
    setPhase(check.length ? 'changed' : 'ready');
    return false;
  }, [slug, m]);
  useEffect(() => {
    if (screen === 'track') return;
    void refresh();
    return () => { generation.current++; };
  }, [refresh, screen]);
  const props = { ...initial, ...fresh };
  if (!props.orderCopy) throw new Error('Live checkout messages are missing');
  return (
    <StorefrontRuntime
      m={props.m}
      source="live"
      slug={props.slug}
      menuVersion={props.menuVersion}
      items={props.items}
      groups={props.groups}
      zones={props.zones}
      taxRateBp={props.taxRateBp}
      orderingEnabled={props.tenant.orderingEnabled}
      locale={props.locale}
      motion={props.motion}
      state={props.state}
      opensAt={props.tenant.opensAt}
    >
      <LiveFlowBody {...props} orderCopy={props.orderCopy}
        menuCheck={{ phase, verify: refresh, retry: () => { void refresh(); } }} />
    </StorefrontRuntime>
  );
}
