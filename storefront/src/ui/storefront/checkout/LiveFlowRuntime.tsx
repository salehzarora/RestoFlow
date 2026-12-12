'use client';

import { useCart } from '@/cart/useCart';
import { CartScope } from '../cart/CartContext';
import { LiveFlowBody } from './LiveFlowBody';
import type { FlowProps } from './FlowRuntime';

// Only the cart can edit a product. The other steps need the same live cart
// and controller but not the product editor, its media or its history hooks.
function CheckoutScope(props: FlowProps & { orderCopy: NonNullable<FlowProps['orderCopy']> }) {
  const { slug, menuVersion, items, groups, zones, taxRateBp, tenant } = props;
  const cart = useCart(slug, menuVersion, items, groups, false);
  const menu = { source: 'live' as const, menuVersion, items, groups, zones, taxRateBp, orderingEnabled: tenant.orderingEnabled };
  return <CartScope cart={cart} menu={menu}><LiveFlowBody {...props} /></CartScope>;
}

/** Selected by the server for live menus; fixture machinery stays outside. */
export function LiveFlowRuntime(props: FlowProps) {
  if (!props.orderCopy) throw new Error('Live checkout messages are missing');
  const StorefrontRuntime = props.CartRuntime;
  if (!StorefrontRuntime) return <CheckoutScope {...props} orderCopy={props.orderCopy} />;
  return (
    <StorefrontRuntime
      m={props.m}
      source="live"
      slug={props.slug}
      menuVersion={props.menuVersion}
      items={props.items}
      groups={props.groups}
      zones={props.zones}
      taxRateBp={props.taxRateBp}
      orderingEnabled={props.tenant.orderingEnabled}
      locale={props.locale}
      motion={props.motion}
      state={props.state}
      opensAt={props.tenant.opensAt}
    >
      <LiveFlowBody {...props} orderCopy={props.orderCopy} />
    </StorefrontRuntime>
  );
}
