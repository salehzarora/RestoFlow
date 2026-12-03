/**
 * Composition root for the search route.
 *
 * A server component, mirroring StorefrontScreen: raw tenant input is
 * sanitised, the theme is derived from the sanitised values, and only the
 * derived tokens reach ThemeScope. The screen itself is a client component
 * because the query is component state - which is what the execution packet
 * decides and what the prototype does; no query-URL behaviour is designed.
 *
 * `StorefrontRuntime` is mounted here WITHOUT a dock slot: search opens the
 * SAME product sheet as the menu (DESIGN_HANDOFF.md:90) but shows no cart dock
 * at phone width.
 *
 * THE WIDE SEAM. At container >= 900px search carries the same persistent cart
 * aside the menu does - the approved inventory lists `PersistentCartAside` for
 * this screen and the prototype's own rule is `showAside = home || search`. It
 * is the SAME component, in the SAME layout, and it is equally NON-FUNCTIONAL:
 * it takes no cart prop, so it cannot show lines, a count, a subtotal, tax or a
 * total, and its checkout CTA is disabled because that route is Phase D.
 *
 * Below 900 the container query hides it, exactly as on the menu. It stays in
 * the document at every width because this is a STATIC export - the same bytes
 * are served to every visitor, so the layout branch cannot be chosen per device
 * on the server, and choosing it in JavaScript would make a layout depend on
 * hydration.
 */
import { checkoutOpeningTime } from '../home/hoursCopy';
import { dirOf, type Locale } from '@/i18n/locales';
import { storefrontMessages } from '@/i18n/storefront';
import { checkoutPath, menuPath } from '@/routes/routes';
import { buildTheme, type Preset } from '@/theme/buildTheme';
import { buildSiteTheme, siteThemeClass } from '@/theme/buildSiteTheme';
import { sanitizeAccent, sanitizePrimary } from '@/theme/sanitize';
import type { StorefrontResolution } from '@/source/types';
import { MenuRuntime } from '../MenuRuntime';
import { packStorefrontMessages } from '@/i18n/storefrontValues';
import { ThemeScope } from '../ThemeScope';
import shell from '../storefront.module.css';
import appearance from '../siteAppearance.module.css';
import home from '../home/home.module.css';
import { AsideSlot } from '../cart/CartRuntime';
import { SearchScreen } from './SearchScreen';

export function Search({
  resolution,
  locale,
  slug,
}: {
  resolution: StorefrontResolution;
  locale: Locale;
  slug: string;
}) {
  const { view, groups, zones, taxRateBp, menuVersion } = resolution;
  const preset: Preset = resolution.preset;
  const m = storefrontMessages(locale);
  const { tenant, categories, items } = view;
  const opensAt = checkoutOpeningTime(tenant, m, resolution.source === 'live');
  const legacyTokens = buildTheme(preset, {
    primary: sanitizePrimary(tenant.brand.primary),
    accent: sanitizeAccent(tenant.brand.accent, preset),
    fontFamily: tenant.brand.fontFamily,
  });
  const tokens = buildSiteTheme(tenant, legacyTokens);

  return (
    <ThemeScope
      tokens={tokens}
      className={`${shell.root} ${appearance[siteThemeClass(tenant.siteTheme)]}`}
      dir={dirOf(locale)}
    >
      {/* No dock slot here: the approved dock condition is menu-only
          (prototype Storefront.dc.html:865 `showCartBar: isMenu && ...`), and
          neither canonical search screenshot shows one. */}
      <MenuRuntime
        copyValues={packStorefrontMessages(m)}
        source={resolution.source}
        slug={slug}
        menuVersion={menuVersion}
        items={items}
        groups={groups}
        zones={zones}
        taxRateBp={taxRateBp}
        orderingEnabled={tenant.service.orderingEnabled}
        locale={locale}
        motion={view.motion}
        state={tenant.service.state}
        opensAt={opensAt}
      >
        {/*
          The SAME wide layout as the menu: `.shell` is the container the 900px
          query measures, so this works inside an embedded preview and not only
          against the viewport.
        */}
        <div className={home.shell}>
          <SearchScreen
            items={items}
            categories={categories}
            menuHref={menuPath(locale, slug)}
            cardMode={view.cardMode}
          />
          <AsideSlot
            state={tenant.service.state}
            opensAt={opensAt}
            checkoutHref={checkoutPath(locale, slug)}
          />
        </div>
      </MenuRuntime>
      <span className={home.srOnly} data-slug={slug} />
    </ThemeScope>
  );
}
