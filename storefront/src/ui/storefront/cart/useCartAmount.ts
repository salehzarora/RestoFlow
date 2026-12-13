import { buildQuote } from '@/money/quote';
import { zoneFor } from '@/source/lookup';
import { useCheckoutDraft } from '../checkout/CheckoutDraftProvider';
import { useCartApi, useMenuData } from './CartContext';

/** Never present a partial or unconfirmed amount as the customer's total. */
export function useCartAmount(subtotal: number) {
  const cart = useCartApi();
  const menu = useMenuData();
  const draft = useCheckoutDraft()?.draft;
  if (!cart?.ready || menu.source !== 'live') return subtotal;
  if (cart.issues.length) return null;
  if (!cart.summary.itemCount || draft?.service !== 'delivery') return subtotal;
  const zone = zoneFor(draft.zoneId, menu.zones);
  if (!zone) return subtotal;
  return buildQuote({ ...menu, cart: cart.pricedState, service: 'delivery', zone }).totalMinor;
}
