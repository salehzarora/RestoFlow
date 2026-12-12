/** Welcome composition; tenant colours are validated by the cinematic theme. */
import { dirOf, type Locale } from '@/i18n/locales';
import type { Preset } from '@/theme/buildTheme';
import { buildSiteTheme, siteThemeClass } from '@/theme/buildSiteTheme';
import type { CampaignModule, MotionMode, Tenant } from '@/source/types';
import { storefrontPath } from '@/routes/routes';
import { Intro } from './Intro';
import { IntroGate } from './IntroGate';
import { BrowseOrderDock } from './request/BrowseOrderDock';
import { ThemeScope } from './ThemeScope';
import shell from './storefront.module.css';
import appearance from './siteAppearance.module.css';

export function StorefrontScreen({
  tenant,
  locale,
  slug,
  campaign,
  orderEndpointOrigin,
  motion = 'full',
}: {
  tenant: Tenant;
  locale: Locale;
  /** The ROUTE slug. The menu route writes the session flag with the route slug
      (a scenario slug resolves to the canonical tenant, so tenant.slug is NOT
      the same string there); the intro route must READ it with the same one. */
  slug: string;
  preset?: Preset;
  campaign?: CampaignModule;
  orderEndpointOrigin?: string;
  motion?: MotionMode;
}) {
  const tokens = buildSiteTheme(tenant);

  return (
    <ThemeScope tokens={tokens} scenePreset={tenant.scenePreset} className={`${shell.root} ${appearance[siteThemeClass(tenant.siteTheme)]}`} dir={dirOf(locale)}>
      <IntroGate slug={slug} homeHref={`${storefrontPath(locale, slug)}/menu`}>
        <Intro tenant={tenant} locale={locale} campaign={campaign} motion={motion} />
        <BrowseOrderDock slug={slug} locale={locale} origin={orderEndpointOrigin} />
      </IntroGate>
    </ThemeScope>
  );
}
