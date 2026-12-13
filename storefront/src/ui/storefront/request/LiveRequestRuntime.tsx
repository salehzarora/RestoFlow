'use client';

import Link from 'next/link';
import { useStatusRefresh } from '../checkout/useLiveOrder';
import type { OrderMessages } from '@/i18n/orders';
import { orderSnapshotCopy, orderStatusCopy } from '@/i18n/orderCopy';
import { acceptanceEtaCopy } from '@/i18n/acceptanceEta';
import { OrderCountdown } from './OrderCountdown';
import type { StorefrontMessages } from '@/i18n/storefront';
import { useDeliveryCopy } from '../checkout/DeliveryCopy';
import type { Locale } from '@/i18n/locales';
import type { OrderController, OrderSnapshot } from '@/orders/contract';
import { BackLink, Banner, Money } from '../checkout/flowParts';
import { ClockIcon, CheckIcon, CloseIcon, InfoIcon } from '../icons';
import { TenantText } from '../TenantText';
import { RestaurantContact } from '../RestaurantContact';
import type { RequestTenant } from './requestParts';
import s from './liveRequest.module.css';

/** Private status reads only; no cancellation, kitchen timeline or demo state. */
export function LiveRequestRuntime({ m, locale, copy, menuHref, controller, snapshot, recoveryReady, tenant, publicPhone, onOrderAgain }: { m: StorefrontMessages; locale: Locale; copy: OrderMessages; menuHref: string; controller: OrderController | null; snapshot: OrderSnapshot; recoveryReady: boolean; tenant: RequestTenant; publicPhone?: string; onOrderAgain: () => void }) {
  const result = snapshot.result;
  const status = result?.status;
  const terminal = status !== undefined && status !== 'pending';
  const declined = status === 'expired' || status === 'rejected';
  const busy = snapshot.phase === 'submitting' || snapshot.phase === 'reconciling';
  useStatusRefresh(controller, snapshot);
  const d = useDeliveryCopy();
  const fee = result?.totals.delivery_fee_minor;
  const delivery = result?.delivery;
  const phase = delivery?.phase;
  const pickup = result?.pickup?.phase;
  const done = pickup === 'picked_up' || pickup === 'cancelled' || phase === 'delivered' || phase === 'failed';
  const current = pickup === 'ready' ? { title: d.pickupReady, body: d.collect }
    : pickup === 'picked_up' ? { title: d.pickedUp, body: d.thanks }
    : pickup === 'cancelled' ? { title: d.cancelled, body: d.contact }
    : phase && phase !== 'pending' ? {
    title: d[phase], body: phase === 'failed' ? d.contact : phase === 'delivered' ? d.thanks : d.pay,
  } : result ? orderStatusCopy(result.status, copy) : null;
  const eta = pickup !== 'ready' && status === 'accepted' && result?.acceptance_eta ? acceptanceEtaCopy(result.acceptance_eta, locale, copy) : null;
  const message = controller === null ? copy.noRecovery : orderSnapshotCopy(snapshot, copy) ?? (result === null ? recoveryReady ? copy.noRecovery : copy.checking : null);
  const arrival = result?.acceptance_eta && delivery && !done ? new Intl.DateTimeFormat(locale, {
    timeZone: result.acceptance_eta.timezone, dateStyle: 'medium', timeStyle: 'short',
  }).format(Date.parse(result.acceptance_eta.ready_at) + delivery.transit_minutes * 60_000) : null;
  const tone = pickup === 'cancelled' || phase === 'failed' ? s.toneBad : status === 'accepted' ? s.toneOk : status === 'rejected' ? s.toneBad : status === 'expired' ? s.toneNeutral : s.toneInfo;
  return <div className={s.screen} data-sf-screen="status" data-sf-web-order="status" data-sf-live-status={status ?? snapshot.phase}>
    <header className={s.head}><BackLink href={menuHref} label={m.back} /><span className={s.headLogo} aria-hidden="true"><span className={s.logoInner}>{tenant.logo === null ? <span className={s.logoInitial}>{tenant.name.trim().slice(0, 1)}</span> : /* eslint-disable-next-line @next/next/no-img-element */ <img src={tenant.logo} alt="" width={40} height={40} decoding="async" />}</span></span><div className={s.headText}><div className={s.headCode}>{copy.status}</div><div className={s.headSub}><TenantText>{tenant.name}</TenantText>{result && <> · {fee !== undefined ? m.delivery : m.pickup}</>}</div></div></header>
    <div className={s.body}>
      {current ? <div className={`${s.card} ${tone}`} data-sf-status-card={status} data-sf-pickup-phase={pickup}>
        <span className={s.cardIcon} aria-hidden="true">{tone === s.toneBad ? <CloseIcon /> : status === 'accepted' ? <CheckIcon /> : <ClockIcon />}</span>
        <div className={s.cardText} role="status" aria-live="polite"><h1 className={s.cardTitle}>{current.title}</h1><p className={s.cardBody}>{current.body}</p>{status === 'rejected' && result?.customer_rejection_reason ? <p className={`${s.cardBody} ${s.customerReason}`} data-sf-customer-rejection-reason="">{copy.rejectionReasonLabel} <TenantText>{result.customer_rejection_reason}</TenantText></p> : null}</div>
      </div> : null}
      {delivery && !declined && !done ? <div className={s.statusSummary} data-sf-delivery-phase={phase}>
        {arrival && result?.acceptance_eta && <>
          <p className={s.cardBody}><OrderCountdown eta={result.acceptance_eta} locale={locale} transit={delivery.transit_minutes} /></p>
          <p className={s.cardBody}>{d.arrival} · <bdi>{arrival}</bdi></p>
        </>}
        <p className={s.cardBody}>{delivery.transit_minutes} {d.transit}</p>
      </div> : eta && !done && result?.acceptance_eta ? <div className={s.statusSummary} data-sf-acceptance-eta=""><p className={s.cardBody}><OrderCountdown eta={result.acceptance_eta} locale={locale} /></p><p className={s.cardBody}>{eta.duration}</p><p className={s.cardBody}>{eta.ready} <bdi>{eta.timezone}</bdi></p></div> : null}
      {message ? <Banner tone="info" icon={<InfoIcon />} title={message} testId={`status-${snapshot.phase}`} alert={!busy} /> : null}
      {snapshot.lastConfirmedAt && result ? <p className={s.checked}>{copy.lastConfirmed} · <time dateTime={new Date(snapshot.lastConfirmedAt).toISOString()}>{new Intl.DateTimeFormat(locale, { hour: 'numeric', minute: '2-digit' }).format(snapshot.lastConfirmedAt)}</time></p> : null}
      {result ? <div className={s.statusSummary} data-sf-server-totals=""><div className={s.lineRow}><span>{m.subtotal}</span><Money minor={result.totals.subtotal_minor} /></div>{
        fee !== undefined ? <><div className={s.lineRow} data-sf-fee-row=""><span>{m.deliveryFee}</span><Money minor={fee} /></div>
          <p className={s.checked}>{d.included}</p></> : <div className={s.lineRow}><span>{copy.taxTotal}</span><Money minor={result.totals.tax_total_minor} /></div>}<div className={s.totalRow}><span>{declined ? copy.previousTotal : done ? m.total : <>{m.total} · {fee !== undefined ? d.pay : copy.payAtPickup}</>}</span><Money minor={result.totals.grand_total_minor} /></div></div> : null}
      {terminal ? <button className={`${s.chatOutline} ${s.primary}`} type="button" disabled={busy} onClick={onOrderAgain} data-sf-status-action="order-again">{status === 'accepted' ? copy.addAnotherOrder : copy.startOrder}</button> : null}
      <div className={s.actions}>
        <Link className={s.chatOutline} href={menuHref} prefetch={false}>{m.browseMenu}</Link>
        {controller && (result || snapshot.phase !== 'idle') ? <button className={s.secondary} type="button" disabled={busy} onClick={() => { void (snapshot.canRetry ? controller.retry() : controller.refresh()); }} data-sf-status-action={snapshot.canRetry ? 'retry-original' : 'refresh'}>{snapshot.canRetry ? copy.retry : copy.refresh}</button> : null}
        <RestaurantContact publicPhone={publicPhone} label={m.callRestaurant} className={s.secondary} />
      </div>
    </div>
  </div>;
}
