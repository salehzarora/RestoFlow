'use server';

import { isLiveMode } from '@/source/mode';
import { liveStorefrontSource } from '@/source/live/adapter';
import { isValidSlug } from '@/theme/sanitize';
import { packFlowCatalog } from '@/ui/storefront/checkout/flowCatalog';

/** Public read only. Neither cart contents nor a customer's details cross this boundary. */
export async function readCurrentMenu(slug: string) {
  try {
    if (typeof slug !== 'string' || !isValidSlug(slug) || !isLiveMode()) return null;
    const result = await liveStorefrontSource(undefined, true).getStorefront(slug);
    if (!result) return null;
    const { view, menuVersion, taxRateBp, groups, zones } = result;
    const { tenant } = view;
    const { state, pickupEnabled, deliveryEnabled, orderingEnabled } = tenant.service;
    return {
      catalog: packFlowCatalog(view.items, groups), menuVersion, taxRateBp, zones, state,
      tenant: {
        logo: tenant.brand.logo, name: tenant.displayName, address: tenant.address,
        city: tenant.city, publicPhone: tenant.phone, pickupEnabled, deliveryEnabled, orderingEnabled,
        hours: tenant.hours, service: tenant.service,
      },
    };
  } catch {
    return null;
  }
}
