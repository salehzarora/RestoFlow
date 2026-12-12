/**
 * The server half of a Phase D route.
 *
 * It resolves the theme and opens the ThemeScope, then hands the client
 * runtime the tenant scalars AND the menu data the route resolved (items,
 * groups, zones, tax rate, cart key). STOREFRONT-READ-001 moved the menu from
 * a client-side fixture import into these props: a live tenant's menu exists
 * only in the document the server rendered for it, so it travels in the RSC
 * payload by design (packet §7.1 - the per-document cost is measured and
 * reported by the output lane, never folded into the static ceiling).
 *
 * A server component, so none of this file reaches the browser.
 */
import { checkoutOpeningTime } from '../home/hoursCopy';
import { dirOf, type Locale } from '@/i18n/locales';
import { buildTheme, type Preset } from '@/theme/buildTheme';
import { sanitizeAccent, sanitizePrimary } from '@/theme/sanitize';
import type { MotionMode, ServiceState, StorefrontResolution } from '@/source/types';
import { JourneyAppearance } from './JourneyAppearance';
import type { FlowProps } from './FlowRuntime';
import { FlowEntry } from './FlowEntry';
import { packFlowCatalog } from './flowCatalog';
import { orderMessages } from '@/i18n/orders';
import { cartDraftCopy } from '@/i18n/cartDraft';
import { storefrontMessages } from '@/i18n/storefront';
import { packStorefrontMessages } from '@/i18n/storefrontValues';

export function FlowScreen({
  resolution,
  locale,
  slug,
  screen,
  CartView,
  DetailsView,
  ReviewView,
  StatusView,
  CartRuntime,
}: {
  resolution: StorefrontResolution;
  locale: Locale;
  slug: string;
} & Pick<FlowProps, 'screen' | 'CartView' | 'DetailsView' | 'ReviewView' | 'StatusView' | 'CartRuntime'>) {
  const { tenant } = resolution.view;
  const preset: Preset = resolution.preset;
  const motion: MotionMode = resolution.view.motion;
  const tokens = buildTheme(preset, {
    primary: sanitizePrimary(tenant.brand.primary),
    accent: sanitizeAccent(tenant.brand.accent, preset),
    fontFamily: tenant.brand.fontFamily,
  });
  const state: ServiceState = tenant.service.state;

  return (
    <JourneyAppearance tenant={tenant} legacyTokens={tokens} dir={dirOf(locale)} payment={screen === 'payment'} source={resolution.source}>
      <FlowEntry
        ReviewView={resolution.source === 'live' ? ReviewView : undefined}
        CartRuntime={resolution.source === 'live' ? CartRuntime : undefined}
        StatusView={resolution.source === 'live' ? StatusView : undefined}
        CartView={resolution.source === 'live' ? CartView : undefined}
        DetailsView={resolution.source === 'live' ? DetailsView : undefined}
        copyValues={packStorefrontMessages(storefrontMessages(locale))}
        source={resolution.source}
        orderCopy={resolution.source === 'live' ? orderMessages(locale) : undefined}
        draftCopy={resolution.source === 'live' && screen === 'cart' ? cartDraftCopy(locale) : undefined}
        locale={locale}
        slug={slug}
        screen={screen}
        state={state}
        motion={motion}
        catalog={packFlowCatalog(resolution.view.items, resolution.groups)}
        zones={resolution.zones}
        taxRateBp={resolution.taxRateBp}
        menuVersion={resolution.menuVersion}
        orderEndpointOrigin={resolution.orderEndpointOrigin}
        tenant={{
          logo: tenant.brand.logo,
          name: tenant.displayName,
          city: tenant.city,
          address: tenant.address,
          publicPhone: tenant.phone,
          opensAt: checkoutOpeningTime(tenant, storefrontMessages(locale), resolution.source === 'live'),
          pickupEnabled: tenant.service.pickupEnabled,
          deliveryEnabled: tenant.service.deliveryEnabled,
          orderingEnabled: tenant.service.orderingEnabled,
        }}
      />
    </JourneyAppearance>
  );
}
