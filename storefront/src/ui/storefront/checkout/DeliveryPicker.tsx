'use client';

import { useLayoutEffect, useRef } from 'react';
import { useDeliveryCopy } from './DeliveryCopy';
import type { StorefrontMessages } from '@/i18n/storefront';
import { formatMoney } from '@/money/format';
import type { Quote } from '@/money/quote';
import type { DeliveryZone } from '@/source/types';
import { CheckIcon, CloseIcon, DeliveryIcon, StoreIcon } from '../icons';
import { TenantText } from '../TenantText';
import { useCheckoutDraft } from './CheckoutDraftProvider';
import css from './delivery.module.css';

export function ZoneTerms({ zone, fee }: { zone: DeliveryZone; fee?: number }) {
  const d = useDeliveryCopy();
  const amount = fee ?? zone.feeMinor;
  return <span className={css.terms}>
    <strong>{amount ? <bdi dir="ltr">{formatMoney(amount)}</bdi> : d.free}</strong>
    <span> · {zone.transitMinutes} {d.transit}</span>
    {zone.minimumMinor ? <span> · {d.minimum} <bdi dir="ltr">{formatMoney(zone.minimumMinor)}</bdi></span> : null}
    {zone.freeFromMinor && zone.feeMinor ? <span> · {d.freeFrom} <bdi dir="ltr">{formatMoney(zone.freeFromMinor)}</bdi></span> : null}
  </span>;
}

/** All selections use the same in-memory draft as checkout. No address on the menu. */
export function DeliveryPicker({ m, zones, pickup, cartQuote, onDismiss }: {
  m: StorefrontMessages; zones: readonly DeliveryZone[]; pickup: boolean; cartQuote?: Quote; onDismiss?: () => void;
}) {
  const api = useCheckoutDraft();
  const modal = useRef<HTMLDialogElement>(null);
  const menu = !cartQuote;
  useLayoutEffect(() => { if (menu) modal.current?.showModal(); }, [menu]);
  const d = useDeliveryCopy();
  const selected = api?.draft.service === 'delivery' ? zones.find(zone => zone.id === api.draft.zoneId) : undefined;
  const isPickup = pickup && api?.draft.service === 'pickup';
  const choose = (zone?: DeliveryZone) => {
    api?.set(zone ? { service: 'delivery', zoneId: zone.id } : { service: 'pickup' });
    modal.current?.close();
  };
  return <>
    {cartQuote && <button type="button" className={css.cart} aria-haspopup="dialog"
      data-sf-delivery-picker="" onClick={() => modal.current?.showModal()}>
      {isPickup ? <StoreIcon /> : <DeliveryIcon />}
      <span>{isPickup ? m.pickup : selected ? <>{m.delivery} · <TenantText>{selected.name}</TenantText></> : d.choose}</span>
      <strong>{m.edit}</strong>
    </button>}
    {cartQuote && !isPickup ? <div className={css.summary} role="status">
      {selected && <ZoneTerms zone={selected} fee={cartQuote.feeMinor} />}
      {cartQuote.shortfallMinor > 0 && <strong>{m.belowMinBody.replace('{d}', formatMoney(cartQuote.shortfallMinor))}</strong>}
      <span>{d.included}</span>
    </div> : null}
    <dialog onClose={onDismiss} className={css.modal} ref={modal} aria-label={d.zones} data-sf-delivery-areas="">
      <div className={css.head}><h2>{d.zones}</h2><button type="button" aria-label={m.close} onClick={() => modal.current?.close()}><CloseIcon /></button></div>
      <p>{d.pay} · {d.included}</p>
      {pickup && <button className={css.option} type="button" onClick={() => choose()} aria-pressed={isPickup}>
        <StoreIcon /><span>{m.pickup}</span>{isPickup && <CheckIcon />}
      </button>}
      {zones.map(zone => <button key={zone.id} className={css.option} type="button" onClick={() => choose(zone)}
        data-sf-zone={zone.id} aria-pressed={selected?.id === zone.id}>
        <DeliveryIcon /><span><TenantText>{zone.name}</TenantText><ZoneTerms zone={zone} /></span>
        {selected?.id === zone.id && <CheckIcon />}
      </button>)}
    </dialog>
  </>;
}
