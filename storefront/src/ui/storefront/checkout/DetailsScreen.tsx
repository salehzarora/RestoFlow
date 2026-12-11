'use client';

/**
 * STEP 1 OF 3 - DETAILS.
 *
 * Two 92px fulfilment cards, the contact pair, and - for delivery only - the
 * address block with its zone pill (DESIGN_HANDOFF.md:126).
 *
 * EVERY FIELD LIVES IN APPLICATION MEMORY. Nothing here writes to storage,
 * builds a URL, or calls anything. Validation is a pure function of the draft
 * and the Quote, so a keystroke can never become a network request carrying a
 * phone number. The form is deliberately NOT a `<form>` element: a native
 * submit would serialise every field into the address bar of a static export.
 *
 * THE CTA DIMS BUT STAYS TAPPABLE. `aria-disabled` is true from the first
 * paint; the DIM appears only after a blocked tap, and that tap scrolls to AND
 * FOCUSES the first problem. The `disabled` attribute is never used here: it
 * would remove the control from the tab order and make the reason unreachable
 * exactly for the visitors who most need it.
 *
 * Field errors appear after a blocked continuation attempt. The phone error
 * has no persistent format guidance or example and never rewrites the draft.
 */
import { useEffect, useLayoutEffect, useRef, useState, type ReactNode } from 'react';
import { useCheckoutDraft, type CheckoutDraft } from './CheckoutDraftProvider';
import {
  FIELD_LIMITS,
  validateCheckout,
  type CheckoutField,
  type CheckoutValidation,
} from './validation';
import { fill } from '@/i18n/fill';
import type { StorefrontMessages } from '@/i18n/storefront';
import type { Quote } from '@/money/quote';
import type { DeliveryZone, MotionMode } from '@/source/types';
import type { OrderMessages } from '@/i18n/orders';
import { CheckIcon, ChevronIcon, DeliveryIcon, PinIcon, StoreIcon } from '../icons';
import { Banner, Bidi, FooterCta, Interpolate, Money, StepHeader } from './flowParts';
import s from './flow.module.css';

/* Stable ids: one checkout per document, so there is nothing to disambiguate. */
const ID = {
  nameError: 'sf-co-name-error',
  phoneError: 'sf-co-phone-error',
  addrError: 'sf-co-addr-error',
  service: 'sf-co-service',
} as const;

export interface FlowTenant {
  readonly logo?: string | null;
  readonly name: string;
  readonly city: string;
  readonly address: string;
  /** Published restaurant contact only; never the customer's draft number. */
  readonly publicPhone?: string;
  readonly opensAt: string;
  readonly pickupEnabled: boolean;
  readonly deliveryEnabled: boolean;
  /** False for a browse-only storefront (STOREFRONT-READ-001). */
  readonly orderingEnabled: boolean;
}

function ServiceCard({
  on,
  off,
  icon,
  name,
  desc,
  bad,
  onPick,
  testId,
}: {
  on: boolean;
  off: boolean;
  icon: ReactNode;
  name: string;
  desc: string;
  bad: boolean;
  onPick: () => void;
  testId: string;
}) {
  return (
    <button
      className={`${s.choice} ${on ? s.choiceOn : ''} ${off ? s.choiceOff : ''} ${
        bad ? s.choiceBad : ''
      }`}
      type="button"
      role="radio"
      aria-checked={on}
      /*
        A service the restaurant has switched off is announced as unavailable
        rather than removed from the tab order: `disabled` would hide the
        "unavailable now" line from exactly the visitors who cannot see it.
      */
      aria-disabled={off ? 'true' : undefined}
      onClick={off ? undefined : onPick}
      data-sf-service={testId}
    >
      <span className={s.choiceTop}>
        <span className={s.choiceIcon} aria-hidden="true">
          {icon}
        </span>
        <span className={s.choiceMark} aria-hidden="true">
          <CheckIcon />
        </span>
      </span>
      <span className={s.choiceName}>{name}</span>
      <span className={s.choiceDesc}>{desc}</span>
    </button>
  );
}

export function DetailsScreen({
  m,
  draft,
  set,
  quote,
  tenant,
  zones,
  motion,
  backHref,
  pending,
  blockedReason = null,
  onContinue,
  onAddItems,
  pickupCopy,
}: {
  m: StorefrontMessages;
  draft: CheckoutDraft;
  set: (patch: Partial<CheckoutDraft>) => void;
  quote: Quote;
  tenant: FlowTenant;
  /** The zones the route's source served (the fixture's; empty for a live tenant). */
  zones: readonly DeliveryZone[];
  motion: MotionMode;
  backHref: string;
  /** True while the quote for the CURRENT cart has not arrived. */
  pending: boolean;
  /**
   * The localised reason ordering is not open (closed / paused), or null.
   * The form stays editable and the draft untouched; only progression is
   * refused, and the control says why (the cart's own pattern, :398).
   */
  blockedReason?: string | null;
  onContinue: () => void;
  /** "add items" leaves the step for the menu; the draft survives the move. */
  onAddItems: () => void;
  /** Present only for the real pickup checkout; it has no payment step. */
  pickupCopy?: OrderMessages;
}) {
  const [touched, setTouched] = useState(false);
  const detailsMissing = useCheckoutDraft()?.detailsMissing;
  const [focusTick, setFocusTick] = useState(0);
  const bodyRef = useRef<HTMLDivElement>(null);

  // Presentation only: one document scroll, including retained notes after a resize.
  useLayoutEffect(() => {
    const body = bodyRef.current;
    if (!body) return;
    const grow = () => {
      for (const field of body.querySelectorAll('textarea')) {
        field.style.height = 'auto';
        field.style.height = `${Math.max(92, field.scrollHeight)}px`;
      }
    };
    grow();
    if (typeof ResizeObserver === 'undefined') return;
    let width = body.clientWidth;
    const observer = new ResizeObserver(() => {
      if (body.clientWidth === width) return;
      width = body.clientWidth;
      grow();
    });
    observer.observe(body);
    return () => observer.disconnect();
  }, [draft.orderNotes, draft.deliveryNotes, draft.service]);

  const available = { pickup: tenant.pickupEnabled, delivery: tenant.deliveryEnabled };
  const v: CheckoutValidation = validateCheckout(draft, quote, available, pickupCopy !== undefined);
  // Nothing is red before the first blocked tap, even on a wholly empty form.
  const bad = (field: CheckoutField) => touched && v.invalid.includes(field);
  const isDelivery = draft.service === 'delivery';

  useEffect(() => {
    if (focusTick === 0) return;
    // Run AFTER the render that applied aria-invalid, or the query matches
    // nothing and the tap silently does nothing at all.
    const target = bodyRef.current?.querySelector<HTMLElement>(
      '[aria-invalid="true"],[role="alert"]',
    );
    // `behavior: 'instant'` throws on pre-2023 engines, so it is not used.
    target?.scrollIntoView({ block: 'center', behavior: 'auto' });
    // FOCUS, not merely scroll: scrolling moves the viewport but leaves a
    // keyboard visitor's focus on the CTA they just pressed.
    target?.focus();
  }, [focusTick]);

  /*
   * A SERVICE THE RESTAURANT HAS SWITCHED OFF MAY NOT ARRIVE PRE-SELECTED.
   *
   * The draft starts on pickup, because it cannot know the tenant. A
   * restaurant that has turned pickup off would therefore open this step with
   * an impossible service already chosen - and validation, which only checks
   * that SOME service is set, would let it through.
   *
   * The prototype forces the switch in one direction only (:659, delivery to
   * pickup). Both directions are the same rule; modelling only one is a
   * prototype shortcut, not a design decision.
   *
   * With BOTH services off NOTHING IS CHANGED - the draft keeps the default it
   * arrived with, so the pickup card still reads as the chosen one while also
   * announcing itself unavailable. That pairing is not pretty, but no design
   * exists for a restaurant that accepts neither service, and inventing a
   * cleared-selection state here would be inventing product behaviour. What
   * matters is that it cannot be ACTED on: the CTA refuses, the step guards
   * read the same validation, and a forced tap says so instead of advancing.
   * Recorded as REVIEW-PENDING for the owner, not silently redesigned.
   */
  const pickupOff = !tenant.pickupEnabled;
  const deliveryOff = !tenant.deliveryEnabled;
  /* Neither service can be ordered: the cards already say so, and the CTA must
     refuse. Shown after a blocked tap, like every other checkout message. */
  const noServiceAvailable = v.blockers.includes('service-unavailable');
  useEffect(() => {
    if (draft.service === 'pickup' && pickupOff && !deliveryOff) set({ service: 'delivery' });
    else if (draft.service === 'delivery' && deliveryOff && !pickupOff) set({ service: 'pickup' });
  }, [deliveryOff, draft.service, pickupOff, set]);

  const zone = quote.zone;
  const served = zone !== null && zone.feeMinor !== null && zone.minimumMinor !== null;
  const belowMin = quote.blockers.includes('below-minimum');

  return (
    <div
      className={`${s.screen} ${motion === 'calm' ? '' : s.motionFull}`}
      data-sf-screen="checkout"
      data-sf-web-order={pickupCopy ? 'details' : undefined}
    >
      <StepHeader m={m} title={m.checkout} backHref={backHref} step={0} pickupOnly={pickupCopy !== undefined} />

      <div className={`${s.body} ${s.bodySteps}`} ref={bodyRef}>
        {pickupCopy && detailsMissing && (!draft.fullName.trim() || !draft.phone.trim()) ? (
          <p className={s.draftNotice} role="status" data-sf-missing-details="">{pickupCopy.detailsMissing}</p>
        ) : null}
        {/* ------------------------------------------------ fulfilment */}
        <section className={s.section}>
          <h2 className={s.sectionTitle} id={ID.service}>
            {m.howReceive}
          </h2>
          <div className={s.choices} role="radiogroup" aria-labelledby={ID.service}>
            {/* Pickup is FIRST in the DOM, so it paints on the start side. */}
            <ServiceCard
              on={draft.service === 'pickup'}
              off={pickupOff}
              icon={<StoreIcon />}
              name={m.pickup}
              desc={
                tenant.pickupEnabled ? fill(m.pickupDesc, { a: tenant.city }) : m.unavailableNow
              }
              bad={bad('service')}
              onPick={() => set({ service: 'pickup' })}
              testId="pickup"
            />
            {pickupCopy === undefined ? <ServiceCard
              on={draft.service === 'delivery'}
              off={deliveryOff}
              icon={<DeliveryIcon />}
              name={m.delivery}
              desc={tenant.deliveryEnabled ? m.deliveryDesc : m.unavailableNow}
              bad={bad('service')}
              onPick={() => set({ service: 'delivery' })}
              testId="delivery"
            /> : null}
          </div>
          {/*
            The approved message for an unanswerable service question is the
            section heading itself (Storefront.dc.html:823 serviceErrorText =
            t.howReceive). It is reused unchanged when the restaurant offers
            neither service - no new copy, and the blocked tap now has something
            to focus.
          */}
          {bad('service') || (touched && noServiceAvailable) ? (
            <div className={s.fieldError} role="alert" tabIndex={-1} data-sf-service-error="">
              {m.howReceive}
            </div>
          ) : null}
        </section>

        {/* ---------------------------------------------------- contact */}
        <section className={s.section}>
          <h2 className={s.sectionTitle}>{m.yourDetails}</h2>

          <label className={s.field}>
            <span className={s.label}>{m.fullName}</span>
            <input
              className={`${s.input} ${bad('fullName') ? s.inputBad : ''}`}
              value={draft.fullName}
              onChange={(e) => set({ fullName: pickupCopy ? e.target.value : e.target.value.slice(0, FIELD_LIMITS.fullName) })}
              autoComplete="name"
              aria-invalid={bad('fullName') ? 'true' : undefined}
              aria-describedby={bad('fullName') ? ID.nameError : undefined}
              data-sf-field="fullName"
            />
          </label>
          {bad('fullName') ? (
            <span className={s.fieldError} role="alert" id={ID.nameError}>
              {/* The design's own message for an empty name is the LABEL. */}
              {m.fullName}
            </span>
          ) : null}

          <label className={s.field}>
            <span className={s.label}>{m.phone}</span>
            <input
              className={`${s.input} ${s.phone} ${bad('phone') ? s.inputBad : ''}`}
              value={draft.phone}
              onChange={(e) => set({ phone: pickupCopy ? e.target.value : e.target.value.slice(0, FIELD_LIMITS.phone) })}
              dir="ltr"
              /* inputmode, NOT type="tel": the pack specifies the keypad hint
                 and nothing else (CONTENT_AND_LOCALIZATION.md:225). */
              inputMode="tel"
              autoComplete="tel"
              aria-invalid={bad('phone') ? 'true' : undefined}
              aria-describedby={bad('phone') ? ID.phoneError : undefined}
              data-sf-field="phone"
            />
          </label>
          {/* No persistent example/help; only an invalid field gets a description. */}
          {bad('phone') ? (
            <span className={`${s.help} ${s.helpBad}`} id={ID.phoneError} role="alert" data-sf-phone-error="">
              {pickupCopy?.phoneError ?? m.phoneError}
            </span>
          ) : null}
        </section>

        {pickupCopy ? <section className={s.section}>
          <label className={s.field}>
            <span className={s.label}>{pickupCopy.orderNotes} · {m.optional}</span>
            <textarea className={s.textarea} rows={3} value={draft.orderNotes}
              onChange={(e) => set({ orderNotes: e.target.value })}
              aria-invalid={bad('orderNotes') ? 'true' : undefined}
              aria-describedby="sf-order-notes-help" data-sf-field="orderNotes" />
          </label>
          <span className={`${s.help} ${bad('orderNotes') ? s.helpBad : ''}`} id="sf-order-notes-help">{pickupCopy.notesLimit}</span>
          <p className={s.help}>{pickupCopy.payAtPickup}</p>
        </section> : null}

        {/* --------------------------------------------------- delivery */}
        {isDelivery ? (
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
                  tenant.pickupEnabled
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
                  aria-describedby={bad('street') || bad('building') ? ID.addrError : undefined}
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
                  aria-describedby={bad('street') || bad('building') ? ID.addrError : undefined}
                  data-sf-field="building"
                />
              </label>
            </div>
            {bad('street') || bad('building') ? (
              <span className={s.fieldError} role="alert" id={ID.addrError}>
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
        ) : null}
      </div>

      <FooterCta
        label={
          blockedReason ?? (
            <>
              {pickupCopy ? m.stepReview : m.stepPayment}
              <ChevronIcon />
            </>
          )
        }
        onActivate={() => {
          // Ordering that is not open admits no step, whatever was typed.
          if (blockedReason !== null) return;
          // A stale total may be SHOWN, but nothing may be ordered against it.
          if (pending) return;
          if (v.ok) {
            onContinue();
            return;
          }
          setTouched(true);
          setFocusTick((n) => n + 1);
        }}
        totalMinor={quote.totalMinor}
        blocked={blockedReason !== null || !v.ok || pending}
        dim={blockedReason !== null || (touched && !v.ok)}
        testId={pickupCopy ? 'to-review' : 'to-payment'}
      />
    </div>
  );
}
