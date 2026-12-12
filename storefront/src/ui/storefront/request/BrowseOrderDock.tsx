import type { ReactNode } from 'react';
import type { Locale } from '@/i18n/locales';
import { orderMessages } from '@/i18n/orders';
import { trackPath } from '@/routes/routes';
import { OrderDockSlot } from './ActiveStatusBoundary';

/** Only published live menus have an order endpoint and a private receipt. */
export function BrowseOrderDock({ slug, locale, origin, children }: {
  slug: string; locale: Locale; origin?: string; children?: ReactNode;
}) {
  if (!origin) return children;
  const { accepted, pending, checking, status, trackOrder } = orderMessages(locale);
  return <OrderDockSlot slug={slug} locale={locale} origin={origin} href={trackPath(locale, slug)}
    labels={{ accepted, pending, checking, status, trackOrder }}>{children}</OrderDockSlot>;
}
