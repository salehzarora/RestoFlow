import type { ReactNode } from 'react';
import { rubikPreloadArabic } from '@/fonts/rubik-preload-arabic';
import { deliveryMessages } from '@/i18n/delivery';
import { CheckoutEntry } from '@/ui/storefront/checkout/CheckoutEntry';
import { sourceMode } from '@/source/mode';

/**
 * Shared segment layout for one tenant's storefront.
 *
 * WHY IT EXISTS: the checkout draft is APPLICATION MEMORY ONLY. It must survive
 * Checkout -> Payment -> Review -> Back without touching any storage, so the
 * provider has to stay mounted across those navigations. A layout at this
 * segment is what the App Router keeps alive during a soft navigation between
 * its child routes; a full-document navigation would correctly destroy it.
 *
 * The provider is keyed by the CANONICAL slug, so one tenant's draft can never
 * be observed by another.
 *
 * It also binds THIS root's font set (two preloaded subsets, one on demand -
 * src/fonts/README.md) on a wrapper element: bound any higher, in the root
 * layout, the pinned toolchain links every root's set into every document.
 */
export default async function SlugLayout({
  children,
  params,
}: {
  children: ReactNode;
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  return (
    <CheckoutEntry source={sourceMode()} slug={slug} deliveryCopy={sourceMode() === 'live' ? deliveryMessages('en') : undefined}>
      <div className={rubikPreloadArabic()} data-sf-fonts="">{children}</div>
    </CheckoutEntry>
  );
}
