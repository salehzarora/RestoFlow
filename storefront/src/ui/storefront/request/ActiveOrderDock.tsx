'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import type { ReactNode } from 'react';
import { useDeliveryCopy } from '../checkout/DeliveryCopy';
import type { Locale } from '@/i18n/locales';
import type { OrderMessages } from '@/i18n/orders';
import { holdsOrder } from '@/orders/activeOrder';
import { cartNavigationHref } from '@/routes/cart-navigation';
import { BrowseOrderStatus } from './BrowseOrderStatus';
import { ClockIcon, CheckIcon } from '../icons';
import { OrderCountdown } from './OrderCountdown';
import s from './activeOrderDock.module.css';

type DockLabels = Pick<OrderMessages, 'pending' | 'accepted' | 'checking' | 'status' | 'trackOrder'>;

export function ActiveOrderDock({ slug, locale, origin, href, labels, children }: {
  slug: string; locale: Locale; origin: string; href: string; labels: DockLabels; children?: ReactNode;
}) {
  const d = useDeliveryCopy();
  const trackHref = cartNavigationHref(href, usePathname());
  return <BrowseOrderStatus slug={slug} origin={origin} fallback={children}>{snapshot => {
    if (snapshot && !holdsOrder(snapshot)) {
      const history = snapshot.result?.status === 'rejected' || snapshot.result?.status === 'expired';
      return <>{children}{history && <Link href={trackHref} prefetch={false} className={s.link} data-sf-track-order="">{labels.trackOrder}</Link>}</>;
    }
    const status = snapshot?.result?.status ?? 'unknown';
    const delivery = snapshot?.result?.delivery;
    const phase = delivery?.phase;
    const done = phase === 'delivered' || phase === 'failed';
    const title = phase && phase !== 'pending' ? d[phase] : status === 'accepted' ? labels.accepted : status === 'pending' ? labels.pending :
      !snapshot || snapshot.phase === 'reconciling' ? labels.checking : labels.status;
    const eta = snapshot?.result?.acceptance_eta;
    return <div className={s.reserve}>
      <Link className={s.active} href={trackHref} prefetch={false}
        data-sf-active-order-dock="" data-status={status} data-sf-track-order="">
        <span className={s.state}>
          <strong aria-live="polite">{title}</strong>
          {status === 'accepted' && eta && !done ? <OrderCountdown eta={eta} locale={locale} transit={delivery?.transit_minutes} /> : null}
        </span>
        <span className={s.action}>{status === 'accepted' ? <CheckIcon /> : <ClockIcon />}{labels.trackOrder}</span>
      </Link>
    </div>;
  }}</BrowseOrderStatus>;
}
