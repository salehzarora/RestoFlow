'use client';

import { lazy, Suspense, useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { zoneFor } from '@/source/lookup';
import { LiveDeliveryFields } from './LiveDeliveryFields';
import { LiveRequestRuntime } from '../request/LiveRequestRuntime';
import { DeliveryPicker } from './DeliveryPicker';
import { buildQuote } from '@/money/quote';
import type { OrderMessages } from '@/i18n/orders';
import { cartPath, checkoutPath, menuPath, reviewPath, trackPath } from '@/routes/routes';
import { markSubmittedLines } from '@/cart/liveCartStorage';
import type { ReviewedQuote, WebOrder } from '@/orders/contract';
import { hasRequest, holdsOrder } from '@/orders/activeOrder';
import { cartNavigationHref } from '@/routes/cart-navigation';
import { useCartApi } from '../cart/CartContext';
import { useCheckoutDraft, EMPTY_DRAFT } from './CheckoutDraftProvider';
import type { FlowProps } from './FlowRuntime';
import type { MenuCheck } from './LiveFlowRuntime';
import { InfoIcon } from '../icons';
import { Banner, CartHeader } from './flowParts';
import { orderingBlocker, orderingReason } from './eligibility';
import { validateCheckout } from './validation';
import { useLiveOrder } from './useLiveOrder';
import s from './flow.module.css';
import tracking from '../request/trackingLink.module.css';

// Keep each form out of the other steps. The status view stays available
// synchronously if the network drops after a reviewed request is sent.
const CartScreen = lazy(() => import('./CartScreen').then(m => ({ default: m.CartScreen })));
const DetailsScreen = lazy(() => import('./DetailsScreen').then(m => ({ default: m.DetailsScreen })));
const LiveReviewScreen = lazy(() => import('./LiveReviewScreen').then(m => ({ default: m.LiveReviewScreen })));

/** Live checkout never reads demo tokens or constructs the fixture gateway. */
export function LiveFlowBody(props: FlowProps & { orderCopy: OrderMessages; menuCheck: MenuCheck }) {
  const { locale, slug, screen, tenant, state, motion, items, groups, taxRateBp, orderEndpointOrigin } = props;
  const { menuCheck } = props;
  const verified = menuCheck.phase === 'ready' || menuCheck.phase === 'changed';
  const m = props.m;
  const copy = props.orderCopy;
  const router = useRouter();
  const pathname = usePathname();
  const cart = useCartApi();
  const draftApi = useCheckoutDraft();
  const draft = draftApi?.draft ?? EMPTY_DRAFT;
  const { controller, snapshot, recoveryReady } = useLiveOrder(orderEndpointOrigin);
  const leaving = useRef(false);
  const feedback = useRef<HTMLDivElement>(null);
  const [offlineReceipt, setOfflineReceipt] = useState(false);
  const mounted = useRef(false);
  useEffect(() => { mounted.current = true; return () => { mounted.current = false; }; }, []);
  const latest = useRef({ cart: cart?.state, draft, screen });
  useEffect(() => { latest.current = { cart: cart?.state, draft, screen }; }, [cart?.state, draft, screen]);
  const zone = zoneFor(draft.zoneId, props.zones);
  const service = draft.service === 'pickup' && !tenant.pickupEnabled && tenant.deliveryEnabled ? 'delivery' : draft.service;
  const quote = useMemo(() => cart ? buildQuote({ source: 'live', cart: cart.pricedState, items, groups, service, zone, taxRateBp }) : null,
    [cart, items, groups, service, zone, taxRateBp]);
  const ready = cart !== null && cart.ready && quote !== null;
  const details = quote ? validateCheckout(draft, quote, { pickup: tenant.pickupEnabled, delivery: tenant.deliveryEnabled }, true) : null;
  const withinLimits = cart !== null && cart.state.lines.length <= 20 && cart.summary.itemCount <= 50;
  const reason = orderingReason(orderingBlocker(state, tenant.orderingEnabled), m, tenant.opensAt);
  const needsReview = !!cart?.issues.length;
  const menuBlock = !verified ? menuCheck.phase === 'failed' ? copy.menuReadFailed : copy.checkingMenu
    : needsReview ? props.draftCopy?.reviewCart ?? m.changedTitle : null;
  const blocked = menuBlock ?? reason ?? (!tenant.pickupEnabled && !tenant.deliveryEnabled ? copy.orderingUnavailable : controller === null ? copy.unsupported
    : !recoveryReady ? copy.checking : holdsOrder(snapshot) ? copy.resolveFirst : null);
  useEffect(() => {
    if (menuCheck.phase === 'failed' || menuCheck.phase === 'changed') {
      feedback.current?.scrollIntoView({ block: 'nearest' });
    }
  }, [menuCheck.phase]);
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
    if (leaving.current || !verified || !recoveryReady || !ready || screen === 'cart' || screen === 'track') return;
    const current = controller?.getSnapshot() ?? snapshot;
    // Old versions bookmarked the receipt at /review. Migrate only an empty
    // review; a visitor carrying a fresh draft always keeps that draft.
    if (screen === 'review' && cart.state.lines.length === 0 && hasRequest(current)) router.replace(hrefs.track);
    else if (needsReview || holdsOrder(current) || !tenant.orderingEnabled || !withinLimits || quote.lines.length === 0) router.replace(hrefs.cart);
    else if (screen === 'payment') router.replace(details?.ok ? hrefs.review : hrefs.checkout);
    else if (screen === 'review' && !details?.ok) {
      if (cart?.draftNotice && (!draft.fullName || !draft.phone)) draftApi?.markDetailsMissing();
      router.replace(hrefs.checkout);
    }
  }, [controller, snapshot, verified, needsReview, cart?.state, recoveryReady, ready, screen, tenant.orderingEnabled, withinLimits, quote, details?.ok, router, hrefs.cart, hrefs.checkout, hrefs.review, hrefs.track, cart?.draftNotice, draft.fullName, draft.phone, draftApi]);

  if (screen === 'track' || (screen === 'review' && offlineReceipt)) {
    return <LiveRequestRuntime m={m} locale={locale} copy={copy} menuHref={hrefs.menu} controller={controller} snapshot={snapshot} recoveryReady={recoveryReady} tenant={{ name: tenant.name, logo: tenant.logo ?? null }} publicPhone={tenant.publicPhone} onOrderAgain={() => {
      if (controller?.startNewOrder().phase !== 'idle') return;
      router.push(hrefs.menu);
    }} />;
  }

  const send = async (order: WebOrder, reviewed: ReviewedQuote) => {
    if (!cart || !controller || leaving.current || !recoveryReady || blocked) return;
    const current = controller.getSnapshot();
    if (holdsOrder(current)) return;
    leaving.current = true;
    let navigating = false;
    try {
      // No request identity, marker or network write until the final public
      // read matches this exact review. Ignore a late response after navigation.
      if (!await menuCheck.verify(cart.state, order, reviewed) || !mounted.current ||
          latest.current.cart !== cart.state || latest.current.draft !== draft || latest.current.screen !== 'review' ||
          controller.getSnapshot() !== current) return;
      if (current.result && controller.startNewOrder().phase !== 'idle') return;
      const ids = cart.state.lines.map(line => line.lineId);
      let marked = false;
      const after = await controller.submit(order, reviewed, requestId => {
        marked = markSubmittedLines(slug, requestId, ids);
        return marked;
      });
      // Recovery of an existing request can race this click. Only retire the
      // contact draft and navigate when this click actually created a request.
      if (marked && hasRequest(after)) {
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
  const pending = <div className={s.screen} data-sf-screen={screen} data-sf-pending=""><CartHeader m={m} backHref={hrefs.menu} count={0} /><div className={s.body} /></div>;
  if (!ready || (screen !== 'cart' && verified && needsReview)) return pending;
  const step = screen === 'cart' ? <CartScreen
    draftCopy={props.draftCopy} canAcceptChanges={verified}
    branchLabel={[tenant.name, tenant.city, tenant.address].filter(Boolean).join(' · ')}
    servicePicker={tenant.deliveryEnabled && <DeliveryPicker m={m} zones={props.zones} pickup={tenant.pickupEnabled} cartQuote={quote} />}
    m={m} cart={cart} quote={quote} menuHref={hrefs.menu} state={state} orderingEnabled={tenant.orderingEnabled} opensAt={tenant.opensAt} motion={motion} notice={null} pending={false} onDismissNotice={() => undefined} onCheckout={() => { if (!blocked && withinLimits) router.push(hrefs.checkout); }} checkoutBlock={withinLimits ? blocked : copy.limits} estimateCopy={copy.estimate} />
    : screen === 'checkout' || screen === 'payment' ? <DetailsScreen m={m} draft={draft} set={draftApi?.set ?? (() => undefined)} quote={quote} tenant={tenant} zones={props.zones} motion={motion} backHref={hrefs.cart} pending={false} blockedReason={blocked} onContinue={() => { if (!blocked && withinLimits && details?.ok) router.push(hrefs.review); }} onAddItems={() => router.push(hrefs.menu)} pickupCopy={copy} DeliveryFields={LiveDeliveryFields} />
    : <LiveReviewScreen m={m} copy={copy} cart={cart} draft={draft} quote={quote} tenant={tenant} motion={motion} backHref={hrefs.checkout} blockedReason={blocked} submittable={recoveryReady && withinLimits && details?.ok === true && tenant.orderingEnabled && state === 'open'} controller={controller} snapshot={snapshot} onSend={send} onEditCart={() => router.push(hrefs.cart)} onEditDetails={() => router.push(hrefs.checkout)} />;
  return <>{trackLink}
    {menuCheck.phase === 'failed' || menuCheck.phase === 'changed' ? <div ref={feedback} className={s.menuFeedback}>
    {menuCheck.phase === 'failed' ? <Banner tone="warn" icon={<InfoIcon />} title={copy.menuReadFailed}
      action={{ label: m.retry, onAction: menuCheck.retry }} testId="menu-retry" /> : null}
    {menuCheck.phase === 'changed' && !needsReview ? <Banner tone="warn" icon={<InfoIcon />}
      title={copy.menuUpdated} testId="menu-updated" /> : null}
    </div> : null}
    <Suspense fallback={pending}>{step}</Suspense></>;
}
