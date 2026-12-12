import { buildQuote } from '@/money/quote';
import { zoneFor } from '@/source/lookup';
import { useCheckoutDraft } from '../checkout/CheckoutDraftProvider';
import { useCartApi, useMenuData } from './CartContext';

/** Include the selected area's fee in both compact cart displays. */
export function useCartAmount(subtotal: number) {
  const cart = useCartApi();
  const menu = useMenuData();
  const draft = useCheckoutDraft()?.draft;
  if (!cart?.ready || !cart.summary.itemCount || menu.source !== 'live' || draft?.service !== 'delivery') return subtotal;
  const zone = zoneFor(draft.zoneId, menu.zones);
  if (!zone) return subtotal;
  return buildQuote({ ...menu, cart: cart.state, service: 'delivery', zone }).totalMinor;
}
