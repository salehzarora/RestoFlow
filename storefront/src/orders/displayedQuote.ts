import type { ResolvedCartLine } from '@/cart/cartModel';
import type { Quote } from '@/money/quote';
import type { ReviewedQuote, WebOrder } from './contract';
import { reviewedQuote } from './priceConsent';
import { invalid } from './validation';

export function displayedQuote(order: WebOrder, lines: readonly ResolvedCartLine[], quote: Quote, menuVersion: string): ReviewedQuote {
  if (order.items.length !== lines.length || quote.lines.length !== lines.length || (order.delivery && !quote.orderable)) invalid();
  if (order.delivery ? quote.service !== 'delivery' || order.delivery.zone_id !== quote.zone?.id : quote.service !== 'pickup') invalid();
  return reviewedQuote({
    profile_version: menuVersion.split('.')[0],
    lines: lines.map((line, i) => {
      const item = order.items[i];
      if (item.menu_item_id !== line.item.id || item.quantity !== line.line.qty || line.line.lineId !== quote.lines[i].lineId) invalid();
      const options = line.groups.flatMap((group) => group.options);
      return {
        base_minor: line.item.priceMinor,
        option_minor: item.modifiers.map((modifier) => options.find((opt) => opt.id === modifier.modifier_option_id)?.priceDeltaMinor),
        line_total_minor: line.totalMinor,
      };
    }),
    ...(order.delivery ? { delivery_fee_minor: quote.feeMinor } : {}),
    subtotal_minor: quote.subtotalMinor, tax_total_minor: quote.taxMinor, grand_total_minor: quote.totalMinor,
  }, order);
}
