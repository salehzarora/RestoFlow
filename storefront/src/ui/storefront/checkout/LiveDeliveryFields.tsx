import type { ComponentProps } from 'react';
import { useDeliveryCopy } from './DeliveryCopy';
import { formatMoney } from '@/money/format';
import { PinIcon } from '../icons';
import type { DeliveryAddressFields } from './DeliveryAddressFields';
import { ZoneTerms } from './DeliveryPicker';
import { Banner, Interpolate, Money } from './flowParts';
import s from './flow.module.css';

export function LiveDeliveryFields({ m, draft, quote, set, zones, bad, onAddItems }:
  ComponentProps<typeof DeliveryAddressFields>) {
  const d = useDeliveryCopy();
  const zone = quote.zone;
  return <section className={s.section} data-sf-address="">
    <h2 className={s.sectionTitle}>{m.address}</h2>
    <label className={s.field}>
      <span className={s.label}>{d.zones}</span>
      <span className={s.selectWrap}>
        <select className={`${s.select} ${bad('zoneId') ? s.inputBad : ''}`} value={zone?.id ?? ''}
          onChange={e => set({ zoneId: e.target.value })} aria-invalid={bad('zoneId')} data-sf-field="zoneId">
          <option value="">{d.choose}</option>
          {zones.map(z => <option key={z.id} value={z.id}>{z.name} · {z.feeMinor ? formatMoney(z.feeMinor) : d.free}</option>)}
        </select>
        <svg className={s.selectChevron} viewBox="0 0 24 24" aria-hidden="true"><path d="M6 9l6 6 6-6" /></svg>
      </span>
    </label>
    {bad('zoneId') && <span className={s.fieldError} role="alert">{d.choose}</span>}
    {zone && <div role="status"><ZoneTerms zone={zone} fee={quote.feeMinor} /></div>}
    {quote.shortfallMinor > 0 && <Banner tone="warn" smallIcon icon={<PinIcon />}
      title={<Interpolate template={m.belowMinBody} values={{ d: <Money minor={quote.shortfallMinor} /> }} />}
      action={{ label: m.addItems, onAction: onAddItems }} testId="below-minimum" />}
    <label className={s.field}>
      <span className={s.label}>{d.address}</span>
      <input className={`${s.input} ${bad('street') ? s.inputBad : ''}`} autoComplete="off"
        value={draft.street} onChange={e => set({ street: e.target.value })} data-sf-field="street"
        aria-invalid={bad('street')} aria-describedby={bad('street') ? 'sf-address-error' : undefined} />
    </label>
    {bad('street') && <span id="sf-address-error" className={s.fieldError} role="alert">{d.invalid}</span>}
    <label className={s.field}>
      <span className={s.label}>{m.deliveryNotes}</span>
      <input className={`${s.input} ${bad('deliveryNotes') ? s.inputBad : ''}`} autoComplete="off"
        value={draft.deliveryNotes} onChange={e => set({ deliveryNotes: e.target.value })} data-sf-field="deliveryNotes"
        aria-invalid={bad('deliveryNotes')} aria-describedby="sf-instructions-help" />
    </label>
    <span className={`${s.help} ${bad('deliveryNotes') ? s.helpBad : ''}`} id="sf-instructions-help">{d.instructions}</span>
    <p className={s.help}>{d.pay} · {d.included}</p>
  </section>;
}
