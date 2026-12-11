/** Presentation adapter for cart/details/review only. Payment never enters it. */
import type { ReactNode } from 'react';
import type { Tenant } from '@/source/types';
import { buildSiteTheme, siteThemeClass } from '@/theme/buildSiteTheme';
import type { ThemeTokens } from '@/theme/buildTheme';
import { ThemeScope } from '../ThemeScope';
import shell from '../storefront.module.css';
import s from './journey.module.css';
import appearance from '../siteAppearance.module.css';

export function JourneyAppearance({ tenant, legacyTokens, dir, payment, source, children }: {
  tenant: Tenant; legacyTokens: ThemeTokens; dir: 'rtl' | 'ltr'; payment: boolean; source: 'live' | 'fixture'; children: ReactNode;
}) {
  if (payment) return <ThemeScope tokens={legacyTokens} className={shell.root} dir={dir}>{children}</ThemeScope>;
  const tokens = buildSiteTheme(tenant, source === 'fixture' ? legacyTokens : undefined);
  return <ThemeScope tokens={tokens} className={`${shell.root} ${appearance[siteThemeClass(tenant.siteTheme)]}`} dir={dir}>
    <div className={s.journey} data-sf-journey="mobile-ordering">{children}</div>
  </ThemeScope>;
}
