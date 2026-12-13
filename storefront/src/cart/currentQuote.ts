import { summarise } from './cartModel';
import { reviewCart } from './cartReview';
import { buildQuote } from '@/money/quote';
import type { ReviewedQuote, WebOrder } from '@/orders/contract';
import { displayedQuote } from '@/orders/displayedQuote';
import { zoneFor } from '@/source/lookup';
import type { CartState, DeliveryZone, MenuItem, ModifierGroup, ServiceState } from '@/source/types';

export interface CurrentMenu {
  readonly menuVersion: string;
  readonly items: readonly MenuItem[];
  readonly groups: readonly ModifierGroup[];
  readonly zones: readonly DeliveryZone[];
  readonly taxRateBp: number;
  readonly state: ServiceState;
  readonly tenant: { orderingEnabled: boolean; deliveryEnabled: boolean; pickupEnabled: boolean };
}

/** Final read before creating a request. Compare the complete price assertion
 * the visitor saw, including modifier prices, delivery and tax. The order
 * service still validates the assertion atomically if the menu changes again. */
export function stillReviewed(menu: CurrentMenu, cart: CartState, order: WebOrder, reviewed: ReviewedQuote): boolean {
  const { items, groups, zones, taxRateBp, menuVersion, tenant } = menu;
  if (menu.state !== 'open' || !tenant.orderingEnabled ||
      !(order.delivery ? tenant.deliveryEnabled : tenant.pickupEnabled)) return false;
  const state = { ...cart, menuVersion };
  if (reviewCart(state, items, groups).issues.length) return false;
  const quote = buildQuote({ source: 'live', cart: state, items, groups, taxRateBp,
    service: order.delivery ? 'delivery' : 'pickup', zone: order.delivery ? zoneFor(order.delivery.zone_id, zones) : null });
  if (!quote.orderable) return false;
  try {
    const shown = displayedQuote(order, summarise(state, items, groups).lines, quote, menuVersion);
    // Both inputs use reviewedQuote's canonical field order.
    return JSON.stringify(shown) === JSON.stringify(reviewed);
  } catch { return false; }
}
