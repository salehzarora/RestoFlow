import { useEffect, useRef, type ReactNode } from 'react';
import { optionSummary, type CartSummary } from '@/cart/cartModel';
import type { OrderMessages } from '@/i18n/orders';
import type { StorefrontMessages } from '@/i18n/storefront';
import { formatMoney } from '@/money/format';
import type { ReviewedQuote, WebOrder } from '@/orders/contract';
import { TenantText } from '../TenantText';
import s from './priceChange.module.css';

export function PriceChangeReview({ order, summary, previous, current, copy, m, onEdit }: {
  order: WebOrder; summary: CartSummary; previous: ReviewedQuote; current: ReviewedQuote;
  copy: OrderMessages; m: StorefrontMessages; onEdit: () => void;
}) {
  const title = useRef<HTMLHeadingElement>(null);
  useEffect(() => { title.current?.focus(); }, [current]);
  const row = (key: string, label: ReactNode, before: number, after: number) =>
    <tr key={key}><th scope="row">{label}</th><td><bdi dir="ltr">{formatMoney(before)}</bdi></td><td><bdi dir="ltr">{formatMoney(after)}</bdi></td></tr>;
  return <section className={s.panel} aria-labelledby="sf-price-title" data-sf-price-change="">
    <h2 id="sf-price-title" tabIndex={-1} ref={title}>{copy.priceChanged}</h2>
    <p>{copy.reviewPrices}</p>
    <table><thead><tr><td /><th scope="col">{copy.previousPrice}</th><th scope="col">{copy.currentPrice}</th></tr></thead>
      {summary.lines.map((resolved, i) => {
        const { item, groups, line } = resolved;
        const before = previous.lines[i], after = current.lines[i];
        const options = groups.flatMap((g) => g.options);
        if (before.base_minor === after.base_minor && before.option_minor.every((price, j) => price === after.option_minor[j])) return null;
        return <tbody key={line.lineId}>
          <tr><th colSpan={3} scope="rowgroup" className={s.item}><TenantText>{item.name}</TenantText> <bdi dir="ltr">×{line.qty}</bdi>
            <small><TenantText>{optionSummary(resolved)}</TenantText></small>
            {line.note ? <small><TenantText>{line.note}</TenantText></small> : null}
          </th></tr>
          {before.base_minor !== after.base_minor ? row('base', copy.unitPrice, before.base_minor, after.base_minor) : null}
          {order.items[i].modifiers.map((modifier, j) => before.option_minor[j] !== after.option_minor[j]
            ? row(modifier.modifier_option_id, <>{copy.extraPrice} · <TenantText>{options.find((o) => o.id === modifier.modifier_option_id)!.name}</TenantText></>, before.option_minor[j], after.option_minor[j])
            : null)}
        </tbody>;
      })}
      <tbody className={s.totals}>
        {row('subtotal', m.subtotal, previous.subtotal_minor, current.subtotal_minor)}
        {current.delivery_fee_minor !== undefined && previous.delivery_fee_minor !== undefined
          ? row('delivery', m.deliveryFee, previous.delivery_fee_minor, current.delivery_fee_minor)
          : row('tax', copy.taxTotal, previous.tax_total_minor, current.tax_total_minor)}
        {row('total', m.total, previous.grand_total_minor, current.grand_total_minor)}
      </tbody></table>
    <button type="button" onClick={onEdit}>{copy.editCart}</button>
  </section>;
}
