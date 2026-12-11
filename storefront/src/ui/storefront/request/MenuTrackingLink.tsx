'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useContext, useEffect, useState, useSyncExternalStore } from 'react';
import { browserRecoveryStorage, readRecovery } from '@/orders/recovery';
import { cartNavigationHref } from '@/routes/cart-navigation';
import { PeekLiveOrder } from '../checkout/LiveOrderProvider';
import s from './trackingLink.module.css';

/** A fresh menu visitor never starts an order transport or a polling timer. */
export function MenuTrackingLink({ slug, href, label, pendingLabel }: { slug: string; href: string; label: string; pendingLabel: string }) {
  const peek = useContext(PeekLiveOrder);
  const controller = peek();
  const snapshot = useSyncExternalStore(controller?.subscribe ?? (() => () => undefined), controller?.getSnapshot ?? (() => null), () => null);
  const [owner, setOwner] = useState<string | null>(null);
  const pathname = usePathname();
  useEffect(() => {
    setOwner(readRecovery(browserRecoveryStorage(), slug).kind === 'record' ? slug : null);
  }, [slug, snapshot]);
  if (owner !== slug) return null;
  return <Link href={cartNavigationHref(href, pathname)} prefetch={false} className={s.link} data-sf-track-order="">{snapshot?.result?.status === 'pending' ? pendingLabel : label}</Link>;
}
