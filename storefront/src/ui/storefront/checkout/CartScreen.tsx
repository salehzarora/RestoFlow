'use client';

/**
 * SCREEN 5 - THE CART.
 *
 * Header with the title and the UNIT count, an optional notice card, the line
 * cards, the totals block and a sticky footer CTA carrying the total. An empty
 * cart replaces the lines AND the totals AND the footer with one empty state
 * offering the menu (DESIGN_HANDOFF.md:110-116).
 *
 * WHAT THIS SCREEN DOES NOT DO:
 *   - It never computes money. Totals come from the Quote, price comparisons
 *     from the cart's review of the current menu.
 *   - It never repairs the cart on the visitor's behalf. A notice TELLS; it
 *     does not remove a line, substitute a product or change a price
 *     (README.md:42-49 truth rules).
 *   - It never infers menu changes from display text or a cart total.
 *
 * DECREMENTING BELOW ONE REMOVES THE LINE, with no undo, because no undo is
 * designed (INTERACTIONS.md:82). The removal is ANNOUNCED, which is the one
 * thing the prototype does not do and a keyboard visitor needs.
 */
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { cartNavigationHref } from '@/routes/cart-navigation';
import { productFrameClass, productImageClass } from '../contentPresentation';
import contentStyles from '../storefront.module.css';
import { useCallback, useState, type ReactNode } from 'react';
import type { CartApi } from '@/cart/useCart';
import type { cartDraftCopy } from '@/i18n/cartDraft';
import { optionSummary, type ResolvedCartLine } from '@/cart/cartModel';
import type { StorefrontMessages } from '@/i18n/storefront';
import { formatMoney } from '@/money/format';
import type { Quote } from '@/money/quote';
import type { MotionMode, ServiceState } from '@/source/types';
import { AlertIcon, InfoIcon, MinusIcon, NoteIcon, PlusIcon, TrolleyIcon } from '../icons';
import { TenantText } from '../TenantText';
import { Announcer, Banner, Bidi, FooterCta, Interpolate, Money, Totals, CartHeader } from './flowParts';
import { fill } from '@/i18n/fill';
import { orderingBlocker, orderingReason } from './eligibility';
import s from './flow.module.css';
import lineStyles from '../cart/cartLine.module.css';
import issues from './cartIssues.module.css';

/**
 * The three designed notices. The KIND is injected; the copy, tone and
 * geometry are locked. `soldOut` deliberately reuses `changedTitle` - there is
 * no sold-out-specific title in the approved pack (Storefront.dc.html:849).
 */
export type CartNoticeKind = 'changed' | 'price' | 'soldOut';

export interface CartNotice {
  readonly kind: CartNoticeKind;
  /** The real item name for `soldOut`. Never a placeholder. */
  readonly itemName?: string;
}

function CartLineCard({
  line,
  m,
  onQty,
  onRemove,
}: {
  line: ResolvedCartLine;
  m: StorefrontMessages;
  onQty: (next: number) => void;
  onRemove: () => void;
}) {
  const mods = optionSummary(line);
  const initial = line.item.name.trim().slice(0, 1);

  return (
    <li className={`${s.line} ${lineStyles.row}`} data-sf-cart-line={line.line.lineId}>
      <span className={`${s.lineMedia} ${lineStyles.thumb} ${productFrameClass(line.item, contentStyles.wholeFrame)}`} data-photo={line.item.carouselCrop ? '' : undefined}>
        {line.item.image === null ? (
          <span className={s.lineNoImg} aria-hidden="true">
            {initial}
          </span>
        ) : (
          /* eslint-disable-next-line @next/next/no-img-element */
          <img
            className={`${s.lineImg} ${productImageClass(line.item, contentStyles.wholeImage)}`}
            src={line.item.image}
            alt=""
            width={128}
            height={128}
            loading="lazy"
            decoding="async"
          />
        )}
      </span>

      <div className={`${s.lineBody} ${lineStyles.content}`}>
        <div className={`${s.lineTop} ${lineStyles.heading}`}>
          <span className={s.lineName}>
            <TenantText>{line.item.name}</TenantText>
          </span>
          <span className={`${s.linePrice} ${lineStyles.price} ${s.ltr}`} dir="ltr" data-sf-line-price="">
            {formatMoney(line.totalMinor)}
          </span>
        </div>

        {mods === '' ? null : (
          <div className={`${s.lineMods} ${lineStyles.description}`}>
            <TenantText>{mods}</TenantText>
          </div>
        )}

        {line.line.note === '' ? null : (
          <div className={`${s.lineNote} ${lineStyles.description}`}>
            <NoteIcon />
            <TenantText>{line.line.note}</TenantText>
          </div>
        )}

        <div className={`${s.lineFoot} ${lineStyles.tools}`}>
          {/* DOM order is decrement, value, increment - so in RTL the "+" side
              paints on the left, exactly as the approved screenshot shows. */}
          <span className={s.stepper} data-sf-stepper="cart">
            <button
              className={s.stepBtn}
              type="button"
              aria-label={m.decrease}
              onClick={() => onQty(line.line.qty - 1)}
              data-sf-dec=""
            >
              <MinusIcon />
            </button>
            <span className={`${s.stepValue} ${s.ltr}`} dir="ltr">
              {line.line.qty}
            </span>
            <button
              className={`${s.stepBtn} ${s.stepPlus}`}
              type="button"
              aria-label={m.increase}
              onClick={() => onQty(line.line.qty + 1)}
              data-sf-inc=""
            >
              <PlusIcon />
            </button>
          </span>

          <span className={s.lineActions} data-sf-line-actions="">
            {/*
              Edit re-opens the SAME product sheet, pre-filled, and the sheet
              replaces this line instead of appending a second one. The two
              data attributes are what StorefrontRuntime's delegation reads;
              it also checks that the line really belongs to this item before
              letting the sheet rewrite it.
            */}
            <button
              className={s.lineAction}
              type="button"
              data-sf-item={line.item.id}
              data-sf-line={line.line.lineId}
            >
              {m.edit}
            </button>
            <button
              className={`${s.lineAction} ${s.lineRemove}`}
              type="button"
              onClick={onRemove}
              data-sf-remove=""
            >
              {m.remove}
            </button>
          </span>
        </div>
      </div>
    </li>
  );
}

type DraftCopy = ReturnType<typeof cartDraftCopy>;

/** Unavailable lines stay in the draft, separately from the priced rows. */
function CartChanges({ cart, m, copy, branchLabel, canAccept, onRemove }: {
  cart: CartApi;
  m: StorefrontMessages;
  copy: DraftCopy;
  branchLabel?: string;
  canAccept: boolean;
  onRemove: (lineId: string, name: string) => void;
}) {
  const branchChanged = cart.issues.some(issue => issue.kind === 'profile');
  const needsConsent = branchChanged || cart.issues.some(issue => issue.kind === 'price' || issue.kind === 'review');
  const excluded = cart.issues.some(issue => issue.kind === 'unavailable' || issue.kind === 'options');

  return (
    <section className={issues.panel} aria-label={copy.reviewCart}>
      <h2 className={issues.title}><AlertIcon /><span role="alert">{copy.reviewCart}</span></h2>
      {excluded ? <p className={issues.helper}>{copy.excluded}</p> : null}
      <ul className={issues.list}>
        {cart.issues.map(({ kind, line, name, previous, current, editable }) => {
          const priced = line && cart.summary.lines.find(row => row.line.lineId === line.lineId);
          const label = name || priced?.item.name || copy.unnamed;
          const options = priced && optionSummary(priced);
          const needsEdit = kind === 'options' || kind === 'unavailable';
          const canEdit = kind === 'options' && editable;
          return (
            <li key={kind + '-' + (line?.lineId ?? '')} className={issues.issue}
              data-sf-cart-issue={kind} data-sf-cart-line={needsEdit ? line?.lineId : undefined}>
              {line ? (
                <>
                  <strong className={issues.name}><TenantText>{label}</TenantText> <bdi dir="ltr">×{line.qty}</bdi></strong>
                  {options ? <span className={issues.detail}><TenantText>{options}</TenantText></span> : null}
                  {line.note ? <span className={issues.note}><TenantText>{line.note}</TenantText></span> : null}
                </>
              ) : null}
              {kind === 'profile' ? (
                <>
                  <span>{copy.profile}</span>
                  {branchLabel ? <strong>{copy.branch} · <TenantText>{branchLabel}</TenantText></strong> : null}
                </>
              ) : null}
              {kind === 'review' && line ? <>
                <span>{copy.renamed}</span>
                <span className={issues.detail}>{copy.previous} · <TenantText>{line.seen?.optionLabels?.join(' · ') ?? ''}</TenantText></span>
              </> : kind === 'review' ? <span>{copy.review}</span> : null}
              {kind === 'price' ? (
                <>
                  <span>{copy.price}</span>
                  <div className={issues.prices}>
                    {previous !== undefined ? <span>{copy.previous} <s><Money minor={previous} /></s></span> : null}
                    {current !== undefined ? <strong>{copy.current} <Money minor={current} /></strong> : null}
                  </div>
                </>
              ) : null}
              {needsEdit && line ? (
                <>
                  <span>{canEdit ? copy.options : copy.unavailable}</span>
                  <div className={issues.actions}>
                    {canEdit ? <button type="button" data-sf-item={line.itemId} data-sf-line={line.lineId}>
                      {m.edit}
                    </button> : null}
                    <button type="button" data-sf-remove="" onClick={() => onRemove(line.lineId, label)}>
                      {m.remove}
                    </button>
                  </div>
                </>
              ) : null}
            </li>
          );
        })}
      </ul>
      {/* A branch confirmation must cover every retained line, including edited options. */}
      {needsConsent && !(branchChanged && excluded) ? <button type="button" className={issues.accept} data-sf-accept-changes=""
        disabled={!canAccept} onClick={cart.acceptChanges}>
        {branchChanged ? copy.acceptBranch : copy.accept}
      </button> : null}
    </section>
  );
}

export function CartScreen({
  m,
  cart,
  quote,
  menuHref,
  state,
  orderingEnabled,
  opensAt,
  motion,
  notice,
  pending,
  onDismissNotice,
  onCheckout,
  checkoutBlock,
  estimateCopy,
  draftCopy,
  canAcceptChanges = true,
  branchLabel,
  servicePicker,
}: {
  m: StorefrontMessages;
  cart: CartApi;
  quote: Quote;
  menuHref: string;
  state: ServiceState;
  /** False for a browse-only storefront: the CTA states why and a notice explains. */
  orderingEnabled: boolean;
  opensAt: string;
  motion: MotionMode;
  notice: CartNotice | null;
  /** True while the quote for the CURRENT cart has not arrived. */
  pending: boolean;
  onDismissNotice: () => void;
  onCheckout: () => void;
  checkoutBlock?: string | null;
  estimateCopy?: string;
  servicePicker?: ReactNode;
  draftCopy?: DraftCopy;
  canAcceptChanges?: boolean;
  branchLabel?: string;
}) {
  const [announcement, setAnnouncement] = useState('');
  const navigationHref = cartNavigationHref(menuHref, usePathname());
  const lines = cart.summary.lines;
  const hasIssues = draftCopy && cart.issues.length > 0;
  // The dock and cart explain the same ordering decision.
  const reason = orderingReason(orderingBlocker(state, orderingEnabled), m, opensAt) ?? checkoutBlock
    ?? (hasIssues ? draftCopy.reviewCart : null);

  const setQty = useCallback(
    (line: ResolvedCartLine, next: number) => {
      if (next <= 0) {
        cart.remove(line.line.lineId);
        // AUTHORED COPY ONLY: the Remove label plus the item name. The pack has
        // no sentence for "X was removed", and inventing one here would be
        // inventing system copy.
        setAnnouncement(`${m.remove} · ${line.item.name}`);
        return;
      }
      cart.update(line.line.lineId, {
        qty: next,
        selections: line.line.selections,
        note: line.line.note,
      });
    },
    [cart, m.remove],
  );

  return (
    <div className={`${s.screen} ${draftCopy ? s.liveCart : ''} ${motion === 'calm' ? '' : s.motionFull}`} data-sf-screen="cart">
      <CartHeader m={m} backHref={navigationHref} count={cart.summary.itemCount} />

      <div className={s.body}>
        {hasIssues ? (
          <CartChanges cart={cart} m={m} copy={draftCopy} branchLabel={branchLabel} canAccept={canAcceptChanges}
            onRemove={(id, name) => {
              cart.remove(id);
              setAnnouncement(`${m.remove} · ${name}`);
            }} />
        ) : cart.draftNotice && draftCopy ? (
          <p className={s.draftNotice} role="status" data-sf-cart-draft={cart.draftNotice}>
            {draftCopy[cart.draftNotice]}
          </p>
        ) : null}
        {/* STOREFRONT-READ-001: the browse-only notice, the one new string family
            (owner decision D5). Informational, no action - the lines below stay. */}
        {state === 'open' && orderingEnabled ? null : (
          <Banner
            tone="info"
            alert={false}
            smallIcon
            icon={<InfoIcon />}
            title={state === 'closed' ? m.closedTitle : state === 'paused' ? m.pausedTitle : m.orderingOfflineTitle}
            body={state === 'closed' ? (opensAt ? fill(m.opensAt, { t: opensAt }) : m.closedBodyNoHours) : state === 'paused' ? m.pausedBody : m.orderingOfflineBody}
            testId={state === 'open' ? 'ordering-off' : state}
          />
        )}
        {notice === null ? null : (
          <Banner
            tone={notice.kind === 'price' ? 'info' : 'warn'}
            icon={notice.kind === 'price' ? <InfoIcon /> : <AlertIcon />}
            title={notice.kind === 'price' ? m.priceTitle : m.changedTitle}
            body={
              notice.kind === 'price' ? (
                <Interpolate
                  template={m.priceBody}
                  values={{ t: <Money minor={quote.totalMinor} /> }}
                />
              ) : notice.kind === 'soldOut' ? (
                <Interpolate
                  template={m.soldOutCart}
                  values={{ i: <Bidi>{notice.itemName ?? ''}</Bidi> }}
                />
              ) : (
                m.changedBody
              )
            }
            action={{ label: m.gotIt, onAction: onDismissNotice }}
            testId={`cart-${notice.kind}`}
          />
        )}

        {lines.length === 0 && !hasIssues ? (
          <div className={s.empty} data-sf-empty="cart">
            <span className={s.emptyTile} aria-hidden="true">
              <TrolleyIcon />
            </span>
            <h2 className={s.emptyTitle}>{m.emptyCart}</h2>
            <p className={s.emptyBody}>{m.emptyCartBody}</p>
            {/* prefetch={false}: see BackLink - a static export serves no
                per-segment RSC payload, so a prefetch is a guaranteed 404. */}
            <Link className={s.emptyCta} href={navigationHref} prefetch={false} data-sf-browse="">
              {m.browseMenu}
            </Link>
          </div>
        ) : (
          <>
            {lines.length > 0 ? <ul className={s.lines}>
              {lines.map((line) => (
                <CartLineCard
                  key={line.line.lineId}
                  line={line}
                  m={m}
                  onQty={(next) => setQty(line, next)}
                  onRemove={() => setQty(line, 0)}
                />
              ))}
            </ul> : null}
            {draftCopy ? <Link className={s.addMore} href={navigationHref} prefetch={false} data-sf-add-more="">
              <PlusIcon />{draftCopy.addMore}
            </Link> : null}
            {lines.length > 0 ? servicePicker : null}
            {lines.length > 0 && estimateCopy ? <p className={s.help} data-sf-estimate="">{estimateCopy}</p> : null}
            {checkoutBlock && (!hasIssues || checkoutBlock !== draftCopy.reviewCart) ? <Banner tone="warn" icon={<InfoIcon />} title={checkoutBlock} alert={false} testId="checkout-block" /> : null}
          </>
        )}

        <Announcer text={announcement} />
      </div>

      {/* The totals block and the footer BOTH disappear with the last line
          (Storefront.dc.html:398, :407). */}
      {lines.length === 0 ? null : (<><div className={s.cartSummary}><Totals quote={quote} m={m} /></div>
        <FooterCta
          label={reason ?? m.checkout}
          onActivate={reason === null && !pending ? onCheckout : () => undefined}
          totalMinor={quote.totalMinor}
          blocked={reason !== null || pending}
          dim={reason !== null}
          live={motion !== 'calm'}
          tall
          testId="cart-checkout"
        /></>
      )}
    </div>
  );
}
