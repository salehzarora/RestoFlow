'use client';

import { useEffect, useMemo, useRef, useState } from 'react';
import dynamic from 'next/dynamic';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { cartDraftCopy } from '@/i18n/cartDraft';
import { buildQuote } from '@/money/quote';
import type { OrderMessages } from '@/i18n/orders';
import { cartPath, checkoutPath, menuPath, reviewPath, trackPath } from '@/routes/routes';
import { markSubmittedLines } from '@/cart/liveCartDraft';
import type { OrderSnapshot, ReviewedQuote, WebOrder } from '@/orders/contract';
import { cartNavigationHref } from '@/routes/cart-navigation';
import { useCartApi } from '../cart/CartContext';
import { useCheckoutDraft, EMPTY_DRAFT } from './CheckoutDraftProvider';
import type { FlowProps } from './FlowRuntime';
import { CartHeader } from './flowParts';
import { orderingBlocker, orderingReason } from './eligibility';
import { validateCheckout } from './validation';
import { useLiveOrder } from './useLiveOrder';
import { LiveReviewScreen } from './LiveReviewScreen';
import { LiveRequestRuntime } from '../request/LiveRequestRuntime';
import s from './flow.module.css';
import tracking from '../request/trackingLink.module.css';

// Keep the receipt available offline from review without loading the cart
// editor and contact form on every checkout screen.
const CartScreen = dynamic(() => import('./CartScreen').then(module => module.CartScreen));
const DetailsScreen = dynamic(() => import('./DetailsScreen').then(module => module.DetailsScreen));

function hasRequest(snapshot: OrderSnapshot) {
  return snapshot.result !== null || snapshot.recovered || ['submitting', 'reconciling', 'unknown', 'not_found', 'unavailable'].includes(snapshot.phase);
}

/** Live checkout never reads demo tokens or constructs the fixture gateway. */
export function LiveFlowBody(props: FlowProps & { orderCopy: OrderMessages }) {
  const { locale, slug, screen, tenant, state, motion, items, groups, taxRateBp, orderEndpointOrigin } = props;
  const m = props.m;
  const copy = props.orderCopy;
  const router = useRouter();
  const pathname = usePathname();
  const cart = useCartApi();
  const draftApi = useCheckoutDraft();
  const draft = draftApi?.draft ?? EMPTY_DRAFT;
  const { controller, snapshot, recoveryReady } = useLiveOrder(orderEndpointOrigin);
  const leaving = useRef(false);
  const [offlineReceipt, setOfflineReceipt] = useState(false);
  const mounted = useRef(false);
  useEffect(() => { mounted.current = true; return () => { mounted.current = false; }; }, []);
  const quote = useMemo(() => cart ? buildQuote({ cart: cart.state, items, groups, service: 'pickup', zone: null, taxRateBp }) : null, [cart, items, groups, taxRateBp]);
  const ready = cart !== null && cart.ready && quote !== null;
  const details = quote ? validateCheckout(draft, quote, { pickup: tenant.pickupEnabled, delivery: false }, true) : null;
  const withinLimits = cart !== null && cart.state.lines.length <= 20 && cart.summary.itemCount <= 50;
  const reason = orderingReason(orderingBlocker(state, tenant.orderingEnabled), m, tenant.opensAt);
  const previousActive = hasRequest(snapshot) && (!snapshot.result || snapshot.result.status === 'pending');
  const blocked = reason ?? (!tenant.pickupEnabled ? copy.orderingUnavailable : controller === null ? copy.unsupported : previousActive ? copy.resolveFirst : null);
  const hrefs = {
    menu: cartNavigationHref(menuPath(locale, slug), pathname),
    cart: cartNavigationHref(cartPath(locale, slug), pathname),
    checkout: cartNavigationHref(checkoutPath(locale, slug), pathname),
    review: cartNavigationHref(reviewPath(locale, slug), pathname),
    track: cartNavigationHref(trackPath(locale, slug), pathname),
  };

  useEffect(() => {
    if (!offlineReceipt || screen !== 'review') return;
    const showTrackingPage = () => router.replace(hrefs.track);
    window.addEventListener('online', showTrackingPage);
    if (navigator.onLine) showTrackingPage();
    return () => window.removeEventListener('online', showTrackingPage);
  }, [offlineReceipt, router, hrefs.track, screen]);

  useEffect(() => {
    if (leaving.current || !recoveryReady || !ready || screen === 'cart' || screen === 'track') return;
    const current = controller?.getSnapshot() ?? snapshot;
    // Old versions bookmarked the receipt at /review. Migrate only an empty
    // review; a visitor carrying a fresh draft always keeps that draft.
    if (screen === 'review' && quote.lines.length === 0 && hasRequest(current)) router.replace(hrefs.track);
    else if (!tenant.orderingEnabled || !withinLimits || quote.lines.length === 0) router.replace(hrefs.cart);
    else if (screen === 'payment') router.replace(details?.ok ? hrefs.review : hrefs.checkout);
    else if (screen === 'review' && !details?.ok) {
      if (cart?.draftNotice && (!draft.fullName || !draft.phone)) draftApi?.markDetailsMissing();
      router.replace(hrefs.checkout);
    }
  }, [controller, snapshot, recoveryReady, ready, screen, tenant.orderingEnabled, withinLimits, quote, details?.ok, router, hrefs.cart, hrefs.checkout, hrefs.review, hrefs.track, cart?.draftNotice, draft.fullName, draft.phone, draftApi]);

  if (screen === 'track' || (screen === 'review' && offlineReceipt)) {
    return <LiveRequestRuntime m={m} locale={locale} copy={copy} menuHref={hrefs.menu} controller={controller} snapshot={snapshot} recoveryReady={recoveryReady} tenant={{ name: tenant.name, logo: tenant.logo ?? null }} publicPhone={tenant.publicPhone} onOrderAgain={() => {
      if (controller?.startNewOrder().phase !== 'idle') return;
      router.push(hrefs.menu);
    }} />;
  }

  const send = async (order: WebOrder, reviewed: ReviewedQuote) => {
    if (!cart || !controller || leaving.current || !recoveryReady || blocked) return;
    const current = controller.getSnapshot();
    if (current.result && current.result.status !== 'pending' && controller.startNewOrder().phase !== 'idle') return;
    leaving.current = true;
    let navigating = false;
    try {
      const ids = cart.state.lines.map(line => line.lineId);
      const after = await controller.submit(order, reviewed, requestId => markSubmittedLines(slug, requestId, ids));
      if (hasRequest(after)) {
        draftApi?.resetIfCurrent(draft);
        if (mounted.current) {
          navigating = true;
          // A new Next route can need an HTML/RSC fetch. Keep the receipt
          // usable in this loaded document until that navigation is possible.
          if (navigator.onLine) router.replace(hrefs.track);
          else setOfflineReceipt(true);
        }
      }
    } finally { if (!navigating) leaving.current = false; }
  };

  const trackLink = hasRequest(snapshot) ? <Link href={hrefs.track} prefetch={false} className={tracking.link} data-sf-track-order="">{snapshot.result?.status === 'pending' ? copy.pendingTrack : copy.trackOrder}</Link> : null;
  if (!ready) return <div className={s.screen} data-sf-screen={screen} data-sf-pending=""><CartHeader m={m} backHref={hrefs.menu} count={0} /><div className={s.body} /></div>;
  if (screen === 'cart') return <>{trackLink}<CartScreen
    draftCopy={cartDraftCopy(locale)}
    m={m} cart={cart} quote={quote} menuHref={hrefs.menu} state={state} orderingEnabled={tenant.orderingEnabled} opensAt={tenant.opensAt} motion={motion} notice={null} pending={false} onDismissNotice={() => undefined} onCheckout={() => { if (!blocked && withinLimits) router.push(hrefs.checkout); }} checkoutBlock={withinLimits ? blocked : copy.limits} estimateCopy={copy.estimate} /></>;
  if (screen === 'checkout' || screen === 'payment') return <>{trackLink}<DetailsScreen m={m} draft={draft} set={draftApi?.set ?? (() => undefined)} quote={quote} tenant={tenant} zones={[]} motion={motion} backHref={hrefs.cart} pending={false} blockedReason={blocked} onContinue={() => { if (!blocked && withinLimits && details?.ok) router.push(hrefs.review); }} onAddItems={() => router.push(hrefs.menu)} pickupCopy={copy} /></>;
  return <>{trackLink}<LiveReviewScreen m={m} copy={copy} cart={cart} draft={draft} quote={quote} tenant={tenant} motion={motion} backHref={hrefs.checkout} blockedReason={blocked} submittable={recoveryReady && withinLimits && details?.ok === true && tenant.orderingEnabled && state === 'open'} controller={controller} snapshot={snapshot} onSend={send} onEditCart={() => router.push(hrefs.cart)} onEditDetails={() => router.push(hrefs.checkout)} /></>;
}
