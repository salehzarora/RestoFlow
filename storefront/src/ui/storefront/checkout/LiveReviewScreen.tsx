'use client';

import { useMemo, useRef, useState } from 'react';
import type { CartApi } from '@/cart/useCart';
import { optionSummary } from '@/cart/cartModel';
import type { OrderController, OrderSnapshot, WebOrder, ReviewedQuote } from '@/orders/contract';
import { useDeliveryCopy } from './DeliveryCopy';
import { displayedQuote } from '@/orders/displayedQuote';
import { PriceChangeReview } from './PriceChangeReview';
import { orderFromCart } from '@/orders';
import type { OrderMessages } from '@/i18n/orders';
import { orderSnapshotCopy } from '@/i18n/orderCopy';
import { fill } from '@/i18n/fill';
import type { StorefrontMessages } from '@/i18n/storefront';
import { formatMoney } from '@/money/format';
import type { Quote } from '@/money/quote';
import type { MotionMode } from '@/source/types';
import type { CheckoutDraft } from './draft';
import type { FlowTenant } from './DetailsScreen';
import { TenantText } from '../TenantText';
import { InfoIcon, PersonIcon, PinIcon } from '../icons';
import { Banner, Bidi, FooterCta, ReviewBlock, StepHeader, Totals } from './flowParts';
import s from './flow.module.css';

export function LiveReviewScreen({ m, copy, cart, draft, quote, tenant, motion, backHref, blockedReason, submittable, controller, snapshot, onSend, onEditDetails, onEditCart }: {
  m: StorefrontMessages; copy: OrderMessages; cart: CartApi; draft: CheckoutDraft; quote: Quote; tenant: FlowTenant; motion: MotionMode; backHref: string; blockedReason: string | null; submittable: boolean; controller: OrderController | null; snapshot: OrderSnapshot; onEditDetails: () => void; onEditCart: () => void;
  onSend: (order: WebOrder, reviewed: ReviewedQuote) => Promise<void>;
}) {
  const d = useDeliveryCopy();
  const delivery = draft.service === 'delivery' ? d : null;
  const [invalid, setInvalid] = useState(false);
  const locked = useRef(false);
  const busy = snapshot.phase === 'submitting' || snapshot.phase === 'reconciling';
  const unresolved = !snapshot.result && ['unknown', 'not_found', 'unavailable'].includes(snapshot.phase);
  const review = useMemo(() => {
    try {
      const order = orderFromCart(cart.state, { name: draft.fullName, phone: draft.phone }, draft.orderNotes,
        draft.service === 'delivery' ? { zone_id: draft.zoneId, address: draft.street, instructions: draft.deliveryNotes } : undefined);
      return { order, shown: displayedQuote(order, cart.summary.lines, quote, cart.state.menuVersion) };
    } catch { return null; }
  }, [cart.state, cart.summary.lines, draft, quote]);
  const change = review ? controller?.priceChangeFor(review.order, review.shown) : null;
  const send = async () => {
    if (!controller || locked.current || busy || unresolved || blockedReason || !submittable) return;
    if (!review) { setInvalid(true); return; }
    locked.current = true;
    setInvalid(false);
    try {
      await onSend(review.order, change?.current ?? review.shown);
    } catch { setInvalid(true); }
    finally { locked.current = false; }
  };
  const stale = delivery && snapshot.error === 'ordering_unavailable';
  const message = invalid ? copy.invalid : stale ? delivery.unavailable : orderSnapshotCopy(snapshot, copy);
  const needsCartEdit = snapshot.phase === 'failure' &&
    (snapshot.error === 'item_unavailable' || snapshot.error === 'modifier_selection_invalid' || snapshot.error === 'menu_unavailable');
  return <div className={`${s.screen} ${motion === 'calm' ? '' : s.motionFull}`} data-sf-screen="review" data-sf-live-checkout="" data-sf-web-order="review">
    <StepHeader m={m} title={m.review} backHref={backHref} step={2} pickupOnly />
    <div className={`${s.body} ${s.bodySteps}`}>
      {change && review ? <PriceChangeReview order={review.order} summary={cart.summary} previous={change.previous} current={change.current} copy={copy} m={m} onEdit={onEditCart} /> : null}
      <div className={s.summary} data-sf-review-lines="">
        {!change ? <div className={s.reviewEdit}>
          <button type="button" className={s.blockEdit} disabled={busy} onClick={onEditCart} data-sf-edit-items="">{copy.editMeals}</button>
        </div> : null}
        <ul className={s.summaryList}>{cart.summary.lines.map((line, i) => <li className={s.summaryLine} key={line.line.lineId}>
          <span className={`${s.qtyChip} ${s.ltr}`} dir="ltr">{line.line.qty}×</span>
          <span className={`${s.summaryText} ${s.liveSummaryText}`}><span className={s.summaryName}><TenantText>{line.item.name}</TenantText></span>
            <span className={s.summaryMods}><TenantText>{optionSummary(line)}</TenantText></span>
            {line.line.note ? <span className={s.summaryNote} data-sf-item-note=""><TenantText>{line.line.note}</TenantText></span> : null}
          </span><span className={`${s.summaryPrice} ${s.ltr}`} dir="ltr">{formatMoney(change?.current.lines[i].line_total_minor ?? line.totalMinor)}</span>
        </li>)}</ul>
        {!change ? <><Totals quote={quote} m={m} bare /><p className={s.help} data-sf-estimate="">{copy.estimate}</p></> : null}
      </div>
      <div className={s.blocks}>
        <ReviewBlock icon={<PinIcon />} label={m.receive} value={delivery ? <>{m.delivery} · <Bidi>{quote.zone?.name ?? ''}</Bidi></> : fill(m.pickupAt, { r: tenant.name })}
          sub={delivery ? <><Bidi>{draft.street}</Bidi>{draft.deliveryNotes && <><br /><Bidi>{draft.deliveryNotes}</Bidi></>}
            <br />{quote.zone?.transitMinutes} {delivery.transit}</> : <TenantText>{tenant.address}</TenantText>} editLabel={m.edit} editName={`${m.edit} · ${m.stepDetails}`} onEdit={onEditDetails} testId="receive" />
        <ReviewBlock icon={<PersonIcon />} label={m.customer} value={<Bidi>{draft.fullName}</Bidi>} sub={<span className={s.ltr} dir="ltr">{draft.phone}</span>} editLabel={m.edit} editName={`${m.edit} · ${m.stepDetails}`} onEdit={onEditDetails} testId="contact" />
      </div>
      {draft.orderNotes ? <section className={s.section} data-sf-order-notes=""><h2 className={s.sectionTitle}>{copy.orderNotes}</h2><TenantText>{draft.orderNotes}</TenantText></section> : null}
      <Banner tone="info" alert={false} smallIcon icon={<InfoIcon />} title={delivery?.pay ?? copy.payAtPickup} body={delivery ? `${delivery.confirm} ${delivery.included}` : copy.sendInfo} testId="truth-notice" />
      {message ? <Banner tone="warn" icon={<InfoIcon />} title={message} testId={`order-${snapshot.phase}`} action={stale ? { label: m.edit, onAction: onEditDetails } : needsCartEdit ? { label: copy.editMeals, onAction: onEditCart } : undefined} /> : null}
    </div>
    <FooterCta label={busy ? m.sending : blockedReason ?? (change ? copy.confirmPrice : m.sendRequest)} onActivate={() => { void send(); }} busy={busy} blocked={busy || unresolved || blockedReason !== null || !submittable} dim={blockedReason !== null} centred testId="send" />
  </div>;
}
