import './browser/helpers/ssr-components.mjs';
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';
import { test } from 'node:test';
import { createElement } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';

// Only Next's routing context is absent from this server render.
const router = registerHooks({
  resolve(specifier, context, next) {
    if (specifier === 'next/link') return next("data:text/javascript,export default 'a'", context);
    if (specifier === 'next/navigation') return next('data:text/javascript,export const usePathname=()=>null,useRouter=()=>({})', context);
    return next(specifier, context);
  },
});
const { Home } = await import('../src/ui/storefront/home/Home.tsx');
router.deregister();
const { fixtureStorefrontSource } = await import('../src/source/storefront.ts');
const { storefrontMessages } = await import('../src/i18n/storefront.ts');

test('a featured meal only takes the suggestion button out of search when the intro is visible', async () => {
  const slug = 'maps-burger';
  const fixture = await fixtureStorefrontSource.getStorefront(slug);
  const { view } = fixture;
  for (const locale of ['ar', 'he', 'en']) {
    for (const showIntro of [false, true]) {
      for (const featured of [true, false]) {
        const hero = featured ? { mode: 'item', itemId: view.items[0].id } : undefined;
        const tenant = { ...view.tenant, menuBanner: { showIntro } };
        const modules = { ...view.modules, campaign: { ...view.modules.campaign, hero } };
        const resolution = { ...fixture, view: { ...view, tenant, modules } };
        const html = renderToStaticMarkup(createElement(Home, { resolution, locale, slug, hrefFor: () => '#' }));
        const buttons = html.match(/<button\b[^>]*data-sf-suggest=""[^>]*>/g) ?? [];
        assert.equal(buttons.length, 1, JSON.stringify({ locale, showIntro, featured }));
        assert.doesNotMatch(buttons[0], /\bdisabled\b/);
        assert.ok(buttons[0].includes(`aria-label="${renderToStaticMarkup(storefrontMessages(locale).suggestItem)}"`));
        assert.equal(html.indexOf(buttons[0]) < html.indexOf('role="search"'), showIntro && featured);
      }
    }
  }
});
