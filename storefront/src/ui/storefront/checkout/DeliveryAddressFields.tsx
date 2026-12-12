import type { StorefrontMessages } from '@/i18n/storefront';
import type { Quote } from '@/money/quote';
import type { DeliveryZone } from '@/source/types';
import type { CheckoutDraft } from './draft';
import { FIELD_LIMITS, type CheckoutField } from './validation';
import { PinIcon } from '../icons';
import { Banner, Bidi, Interpolate, Money } from './flowParts';
import s from './flow.module.css';

const ADDRESS_ERROR_ID = 'sf-co-addr-error';

export function DeliveryAddressFields({ m, draft, set, quote, zones, pickupEnabled, bad, onAddItems }: {
  m: StorefrontMessages;
  draft: CheckoutDraft;
  set: (patch: Partial<CheckoutDraft>) => void;
  quote: Quote;
  zones: readonly DeliveryZone[];
  pickupEnabled: boolean;
  bad: (field: CheckoutField) => boolean;
  onAddItems: () => void;
}) {
  const zone = quote.zone;
  const served = zone !== null && zone.feeMinor !== null && zone.minimumMinor !== null;
  const belowMin = quote.blockers.includes('below-minimum');

  return (
    <section className={s.section} data-sf-address="">
      <h2 className={s.sectionTitle}>{m.address}</h2>

      <label className={s.field}>
        <span className={s.label}>{m.city}</span>
        <span className={s.selectWrap}>
          <select
            className={`${s.select} ${bad('zoneId') ? s.inputBad : ''}`}
            value={draft.zoneId}
            onChange={(e) => set({ zoneId: e.target.value })}
            aria-invalid={bad('zoneId') ? 'true' : undefined}
            data-sf-field="zoneId"
          >
            <option value="">{m.chooseCity}</option>
            {/*
              NO dir="auto" here. An <option> is a structural block, and
              `dir="auto"` on one resolves its own alignment from the
              first strong character - so one Arabic town in an English
              list would jump to the opposite edge from its neighbours.
              The list keeps the page direction; a <select> gives no
              inner run to isolate.
            */}
            {zones.map((z) => (
              <option key={z.id} value={z.id}>
                {z.name}
              </option>
            ))}
          </select>
          <svg className={s.selectChevron} viewBox="0 0 24 24" aria-hidden="true">
            <path d="M6 9l6 6 6-6" />
          </svg>
        </span>
      </label>

      {/* The zone pill: info when served, danger out of zone, warning
          below the minimum. One action at most, and never a "0" fee. */}
      {zone === null ? null : !served ? (
        <Banner
          tone="bad"
          smallIcon
          icon={<PinIcon />}
          title={
            <Interpolate template={m.outsideZone} values={{ z: <Bidi>{zone.name}</Bidi> }} />
          }
          body={m.outsideZoneBody}
          /* A-4: with pickup switched off this recovery would be a dead
             end, so it is withheld rather than offered and refused. */
          action={
            pickupEnabled
              ? { label: m.switchPickup, onAction: () => set({ service: 'pickup' }) }
              : undefined
          }
          testId="outside-zone"
        />
      ) : belowMin ? (
        <Banner
          tone="warn"
          smallIcon
          icon={<PinIcon />}
          title={
            <Interpolate
              template={m.belowMin}
              values={{
                z: <Bidi>{zone.name}</Bidi>,
                m: <Money minor={zone.minimumMinor ?? 0} />,
              }}
            />
          }
          body={
            <Interpolate
              template={m.belowMinBody}
              values={{ d: <Money minor={quote.shortfallMinor} /> }}
            />
          }
          action={{ label: m.addItems, onAction: onAddItems }}
          testId="below-minimum"
        />
      ) : (
        <Banner
          tone="acc"
          smallIcon
          alert={false}
          icon={<PinIcon />}
          title={
            <Interpolate
              template={m.zoneInfo}
              values={{
                z: <Bidi>{zone.name}</Bidi>,
                f: <Money minor={zone.feeMinor ?? 0} />,
                m: <Money minor={zone.minimumMinor ?? 0} />,
              }}
            />
          }
          testId="zone-info"
        />
      )}

      <label className={s.field}>
        <span className={s.label}>{m.area}</span>
        <input
          className={s.input}
          value={draft.area}
          onChange={(e) => set({ area: e.target.value.slice(0, FIELD_LIMITS.area) })}
          data-sf-field="area"
        />
      </label>

      <div className={s.pair}>
        <label className={s.field}>
          <span className={s.label}>{m.street}</span>
          <input
            className={`${s.input} ${bad('street') ? s.inputBad : ''}`}
            value={draft.street}
            onChange={(e) => set({ street: e.target.value.slice(0, FIELD_LIMITS.street) })}
            aria-invalid={bad('street') ? 'true' : undefined}
            aria-describedby={bad('street') || bad('building') ? ADDRESS_ERROR_ID : undefined}
            data-sf-field="street"
          />
        </label>
        <label className={s.field}>
          <span className={s.label}>{m.building}</span>
          <input
            className={`${s.input} ${bad('building') ? s.inputBad : ''}`}
            value={draft.building}
            onChange={(e) =>
              set({ building: e.target.value.slice(0, FIELD_LIMITS.building) })
            }
            aria-invalid={bad('building') ? 'true' : undefined}
            aria-describedby={bad('street') || bad('building') ? ADDRESS_ERROR_ID : undefined}
            data-sf-field="building"
          />
        </label>
      </div>
      {bad('street') || bad('building') ? (
        <span className={s.fieldError} role="alert" id={ADDRESS_ERROR_ID}>
          {/* ONE shared message for the pair, as designed. */}
          {`${m.street} · ${m.building}`}
        </span>
      ) : null}

      <label className={s.field}>
        <span className={s.label}>{m.apt}</span>
        <input
          className={s.input}
          value={draft.apartment}
          onChange={(e) =>
            set({ apartment: e.target.value.slice(0, FIELD_LIMITS.apartment) })
          }
          data-sf-field="apartment"
        />
      </label>

      <label className={s.field}>
        <span className={s.label}>{m.deliveryNotes}</span>
        <textarea
          className={s.textarea}
          rows={2}
          value={draft.deliveryNotes}
          onChange={(e) =>
            set({ deliveryNotes: e.target.value.slice(0, FIELD_LIMITS.deliveryNotes) })
          }
          data-sf-field="deliveryNotes"
        />
      </label>
    </section>
  );
}
