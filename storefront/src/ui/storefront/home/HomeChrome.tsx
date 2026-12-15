'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { Fragment, useEffect, useLayoutEffect, useRef, useState, type ReactNode } from 'react';
import { markIntroSeen, isAnnouncementDismissed, markAnnouncementDismissed } from '@/session/uiSession';
import { useMenuMessages } from '../MenuRuntime';
import { fill } from '@/i18n/fill';
import type { Locale } from '@/i18n/locales';
import type { CampaignModule, CardMode, Category, Tenant } from '@/source/types';
import { searchItems } from '@/source/search';
import { cartPath } from '@/routes/routes';
import { formatMoney } from '@/money/format';
import { MenuBanner } from './MenuBanner';
import { cartNavigationHref } from '@/routes/cart-navigation';
import { AlertIcon, CloseIcon, SearchIcon, TrolleyIcon, StoreIcon, DeliveryIcon } from '../icons';
import { TenantText } from '../TenantText';

import { RestaurantContact } from '../RestaurantContact';
import type { DeliveryPicker } from '../checkout/DeliveryPicker';
import { useCheckoutDraft } from '../checkout/CheckoutDraftProvider';
import { useCartAmount } from '../cart/useCartAmount';
import { useCartApi, useMenuData } from '../cart/CartContext';
import { BrandLockup, CampaignHero } from './HomeParts';
import { MenuSection } from './MenuParts';
import { ProductCarousel } from './ProductCarousel';
import { chooseSuggestion, suggestionPool } from './suggestions';
import contentStyles from '../storefront.module.css';
function NoResultsTitle({ template, query }: { template: string; query: string }) { const at = template.indexOf('{q}'); return at < 0 ? <>{template}</> : <>{template.slice(0, at)}<bdi>{query}</bdi>{template.slice(at + 3)}</>; }
function MenuTitle({ text, locale }: { text: string; locale: Locale }) {
  const word = locale === 'ar' ? 'مزاج' : locale === 'en' ? 'mood' : '';
  const at = word ? text.indexOf(word) : -1;
  return at < 0 ? <>{text}</> : <>{text.slice(0, at)}<span className={styles.menuAccent}>{word}</span>{text.slice(at + word.length)}</>;
}
function CategoryIcon({ path, image }: { path: string; image: string | null }) {
  return image === null ? <svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d={path} /></svg> : (
    /* eslint-disable-next-line @next/next/no-img-element */
    <img className={contentStyles.categoryImage} src={image} alt="" width={24} height={24} loading="lazy" decoding="async" />
  );
}
import styles from './home.module.css';
import cartLine from '../cart/cartLine.module.css';
const brand = styles;


/** Presentation state only. Product/cart/order authority stays in StorefrontRuntime. */
export function HomeChrome({ addMore, tenant, locale, slug, language, categories, cardMode, announcement, announcementSegments, heroTitle, heroSubline, heroContent, notice, empty, cart }: {
  addMore: string; tenant: Tenant; locale: Locale; slug: string; language: ReactNode;
  categories: readonly Category[]; cardMode: CardMode;
  announcement: string | null; announcementSegments?: readonly string[]; heroTitle: string; heroSubline: string; heroContent?: CampaignModule['hero']; notice: ReactNode; empty: ReactNode; cart: ReactNode;
}) {
  const m = useMenuMessages();
  const { items, source, zones } = useMenuData();
  const cartHref = cartNavigationHref(cartPath(locale, slug), usePathname());
  const [active, setActive] = useState(categories[0]?.id ?? '');
  const [query, setQuery] = useState('');
  const [picks, setPicks] = useState(false);
  const [dismissed, setDismissed] = useState(false);
  const [cartOpen, setCartOpen] = useState(false);
  const [categoryTarget, setCategoryTarget] = useState<string | null>(null);
  const dialog = useRef<HTMLDialogElement>(null);
  const transferringToProduct = useRef(false);
  const search = useRef<HTMLInputElement>(null);
  const categoryNav = useRef<HTMLElement>(null);
  const delivery = useCheckoutDraft()?.draft;
  const [Picker, setPicker] = useState<typeof DeliveryPicker | null>(null);
  const [loadingZones, setLoadingZones] = useState(false);
  const [zoneError, setZoneError] = useState(false);
  const openDelivery = async () => {
    setLoadingZones(true);
    setZoneError(false);
    try {
      const { DeliveryPicker } = await import('../checkout/DeliveryPicker');
      setPicker(() => DeliveryPicker);
    } catch { setZoneError(true); }
    finally { setLoadingZones(false); }
  };
  const cartApi = useCartApi();
  const count = cartApi?.ready ? cartApi.summary.itemCount : 0;
  const subtotal = useCartAmount(cartApi?.ready ? cartApi.summary.subtotalMinor : 0);
  const showIntro = tenant.menuBanner?.showIntro !== false;
  const hasBanner = Boolean(tenant.menuBanner?.enabled && (tenant.menuBanner.image || tenant.menuBanner.layout === 'responsive' && tenant.menuBanner.desktopImage));
  useEffect(() => { markIntroSeen(slug); }, [slug]);
  useLayoutEffect(() => { setDismissed(isAnnouncementDismissed(slug)); }, [slug]);
  useEffect(() => {
    if (!cartOpen) return;
    const node = dialog.current;
    if (!node) return;
    const opener = document.activeElement;
    node.showModal();
    document.body.classList.add(styles.bodyLock);
    return () => {
      node.close(); document.body.classList.remove(styles.bodyLock);
      if (!transferringToProduct.current && opener instanceof HTMLElement && opener.isConnected) opener.focus();
      transferringToProduct.current = false;
    };
  }, [cartOpen]);
  useEffect(() => {
    const shortcut = (e: KeyboardEvent) => {
      const target = e.target;
      if (e.key === '/' && !e.ctrlKey && !e.metaKey && !e.altKey && target instanceof HTMLElement && !target.closest('input,textarea,[contenteditable="true"],dialog,[role="dialog"],[aria-modal="true"]')) { e.preventDefault(); search.current?.focus(); }
    };
    document.addEventListener('keydown', shortcut);
    return () => document.removeEventListener('keydown', shortcut);
  }, []);
  // A refreshed menu can remove the selected category while this UI is retained.
  const activeCategory = categories.some(c => c.id === active) ? active : categories[0]?.id ?? '';
  const shown = query.trim() ? searchItems(items, query) : picks ? items.filter(i => i.featured && !i.soldOut) : items;
  const selected = categories.find(c => c.id === activeCategory);
  useLayoutEffect(() => {
    if (categoryTarget === null) return;
    const heading = document.getElementById(`sf-cat-title-${categoryTarget}`);
    const section = document.getElementById(`sf-cat-${categoryTarget}`);
    if (section && heading) {
      section.scrollIntoView({ block: 'start', behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
      heading.focus({ preventScroll: true });
    }
    setCategoryTarget(null);
  }, [categoryTarget, activeCategory]);
  useEffect(() => {
    if (query.trim() || picks) return;
    const sections = categories.map(category => document.getElementById(`sf-cat-${category.id}`)).filter((node): node is HTMLElement => node !== null);
    const observer = new IntersectionObserver(() => {
      const line = (categoryNav.current?.getBoundingClientRect().bottom ?? 140) + 24;
      const visible = sections.find(section => { const rect = section.getBoundingClientRect(); return rect.bottom > line && rect.top < window.innerHeight * .7; });
      if (visible) setActive(visible.id.slice('sf-cat-'.length));
    }, { threshold: [0, .25, .5, .75, 1] });
    sections.forEach(section => observer.observe(section));
    return () => observer.disconnect();
  }, [categories, query, picks]);
  useEffect(() => {
    const navigateCategory = (event: MouseEvent) => {
      const trigger = event.target instanceof Element ? event.target.closest<HTMLButtonElement>('button[data-sf-category]') : null;
      const id = trigger?.dataset.sfCategory;
      if (!trigger || trigger.disabled || !id || !categories.some(category => category.id === id) || !items.some(item => item.categoryId === id)) return;
      event.preventDefault(); setActive(id); setPicks(false); setQuery(''); setCategoryTarget(id);
    };
    document.addEventListener('click', navigateCategory);
    return () => document.removeEventListener('click', navigateCategory);
  }, [categories, items]);
  const candidates = suggestionPool(items, activeCategory, picks);
  // Capture runs synchronously before the unchanged document-level opener.
  // It owns URL/history, item validation, modifiers and focus restoration.
  const prepareSuggestion = (button: HTMLButtonElement) => {
    delete button.dataset.sfItem;
    delete button.dataset.sfLine;
    if (button.disabled) return;
    const item = chooseSuggestion(candidates, Math.random());
    if (item === null) return;
    button.dataset.sfItem = item.id;
    button.focus({ preventScroll: true });
  };
  // Only a visible hero hosts the suggestion button. Otherwise it stays beside search.
  const heroItem = showIntro && heroContent?.mode === 'item' ? items.find(item => item.id === heroContent.itemId) : undefined;
  const suggestion = <>
    <button className={styles.suggest} data-sf-suggest="" type="button" aria-label={m.suggestItem} disabled={candidates.length === 0} aria-disabled={candidates.length === 0 ? 'true' : undefined} aria-describedby={candidates.length === 0 ? 'sf-suggest-empty' : undefined} title={candidates.length === 0 ? m.suggestionEmpty : picks ? m.chefPicks : selected?.name}
      onClickCapture={e => prepareSuggestion(e.currentTarget)} onKeyDownCapture={e => {
        if (e.key !== 'Enter' && e.key !== ' ') return;
        if (e.repeat) { delete e.currentTarget.dataset.sfItem; delete e.currentTarget.dataset.sfLine; e.preventDefault(); return; }
        prepareSuggestion(e.currentTarget);
      }}><svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><rect x="3" y="3" width="18" height="18" rx="5" /><path d="M8 8h.01M16 8h.01M12 12h.01M8 16h.01M16 16h.01" strokeWidth="3" /></svg>{m.suggestItem}</button>
    {candidates.length === 0 ? <span className={styles.srOnly} id="sf-suggest-empty" role="status">{m.suggestionEmpty}</span> : null}
  </>;
  const hero = heroItem ? <CampaignHero tenant={tenant} m={m} eyebrow={m.heroEyebrow} title={heroTitle} subline={heroSubline} content={heroContent} item={heroItem} suggestion={suggestion} /> : null;
  const switchCategory = (id: string) => { setActive(id); setPicks(false); setQuery(''); setCategoryTarget(id); };
  // Close the native top layer before the existing delegated product opener runs.
  // Enter/Space is intercepted by that opener, so waiting for click is insufficient.
  const transferToProduct = (target: EventTarget | null) => {
    if (!(target instanceof Element) || !target.closest('[data-sf-item]')) return;
    transferringToProduct.current = true;
    dialog.current?.close();
    setCartOpen(false);
  };
  const chrome = <>
    <header className={styles.header} data-sf-module="compact">
      <div className={`${styles.inner} ${styles.headerInner}`}>
        <a className={styles.brandLink} href="#" aria-label={tenant.displayName}><BrandLockup tenant={tenant} /></a>
        <nav className={styles.headerNav} aria-label={m.menuLabel}><a href="#sf-menu">{m.menuLabel}</a><button type="button" onClick={() => { setPicks(true); setQuery(''); document.getElementById('sf-menu')?.scrollIntoView({block:'start', behavior:'auto'}); }}>{m.chefPicks}</button><a href="#sf-find">{m.findUs}</a></nav>
        <div className={styles.headerActions}>
          <RestaurantContact publicPhone={tenant.phone} label={m.callRestaurant} iconOnly className={styles.headerPhone} />{language}
          <button className={brand.cartTrigger} data-sf-cart-trigger="" type="button" onClick={() => setCartOpen(true)}
            aria-label={`${m.cart}: ${count} · ${subtotal === null ? m.changedTitle : formatMoney(subtotal)}`}>
            <span className={brand.cartGlyph}><TrolleyIcon /><b>{count}</b></span>
            {subtotal === null ? <span title={m.changedTitle} data-sf-cart-review="header"><AlertIcon /></span>
              : <span className={brand.headerTotal} dir="ltr">{formatMoney(subtotal)}</span>}
            <span className={styles.srOnly}>{m.yourChoices}</span>
          </button>
        </div>
      </div>
    </header>
    <div className={`${brand.orderStatus} ${styles.inner}`} data-sf-order-status="">
      <span data-state={tenant.service.state} className={tenant.service.state === 'open' ? styles.stateOpen : tenant.service.state === 'closed' ? styles.stateClosed : styles.statePaused}><i className={styles.stateDot} aria-hidden="true" />{tenant.service.state === 'open' ? m.openNow : tenant.service.state === 'closed' ? m.closed : m.paused}</span>
      <span><StoreIcon />{tenant.service.pickupEnabled ? m.pickup : m.pickupOff}</span>
      <span>{source === 'live' && tenant.service.deliveryEnabled
        ? <><button className={styles.deliveryTrigger} type="button" aria-haspopup="dialog" onClick={openDelivery}
            aria-busy={loadingZones} disabled={loadingZones} data-sf-delivery-picker="">
            <DeliveryIcon />{zoneError ? m.unavailableNow : m.delivery}
            {loadingZones ? '…' : delivery?.service === 'delivery' && delivery.zoneId ? '✓' : '▾'}
          </button>
          {Picker && <Picker m={m} zones={zones} pickup={tenant.service.pickupEnabled} onDismiss={() => setPicker(null)} />}</>
        : <><DeliveryIcon />{tenant.service.deliveryEnabled ? m.delivery : m.deliveryOff}</>}</span>
    </div>
    {showIntro ? hero : null}
    {announcement === null || dismissed ? null : <div className={styles.announce} data-sf-module="announce" role="status"><span aria-hidden="true">✦</span><span dir="auto">{announcementSegments?.length ? announcementSegments.map((segment, index) => <Fragment key={index}>{index ? <span aria-hidden="true"> ✦ </span> : null}<TenantText>{segment}</TenantText></Fragment>) : <TenantText>{announcement}</TenantText>}</span><span aria-hidden="true">✦</span><button className={styles.announceClose} type="button" aria-label={m.close} onClick={() => { setDismissed(true); markAnnouncementDismissed(slug); }}><CloseIcon /></button></div>}
    {notice}
  </>;
  const responsive = hasBanner && tenant.menuBanner?.layout === 'responsive';
  return <>
    <div className={styles.topScene} data-sf-menu-top="" data-sf-has-banner={hasBanner ? '' : undefined}>
    {responsive ? <div data-sf-banner-chrome="">{chrome}</div> : chrome}
    <MenuBanner className={`${styles.menuBanner}${tenant.menuBanner?.layout === 'responsive' ? ' ' + styles.responsiveBanner : ''}`} banner={tenant.menuBanner} />
    {hasBanner && tenant.menuBanner?.layout !== 'responsive' ? <div className={styles.sceneWindow} data-sf-scene-window="" data-sf-hero={showIntro && hero !== null ? '' : undefined} aria-hidden="true" /> : null}
    {empty == null ? <div className={`${styles.inner} ${styles.topControls} ${styles.menuHeading}`}>{showIntro ? <div className={styles.menuIntro}><p className={styles.eyebrow}>{m.menuEyebrow}<span>{m.menuCaption}</span></p><h2><MenuTitle text={m.menuHeading} locale={locale} /></h2></div> : null}<div className={styles.searchControls}><form className={styles.searchBox} role="search" onSubmit={e => e.preventDefault()}><SearchIcon /><input ref={search} type="search" autoComplete="off" maxLength={80} value={query} onChange={e => { setQuery(e.target.value); setPicks(false); }} placeholder={m.searchPh} aria-label={m.search} />{query ? <button type="button" aria-label={m.clearSearch} onClick={() => { setQuery(''); search.current?.focus(); }}><CloseIcon /></button> : <kbd aria-hidden="true">/</kbd>}</form>{heroItem ? null : <div className={styles.suggestionSlot}>{suggestion}</div>}</div></div> : null}
    </div>
    {empty ?? <section className={`${styles.inner} ${styles.menu}`} id="sf-menu" aria-label={m.menuLabel}>
      <div className={brand.categoryWrap}><nav ref={categoryNav} className={brand.rail} aria-label={m.menuLabel} data-sf-module="categories">{categories.map(category => <button className={`${brand.chip} ${category.id === activeCategory && !query && !picks ? brand.chipActive : ''}`} type="button" key={category.id} aria-current={category.id === activeCategory && !query && !picks ? 'true' : undefined} onClick={() => switchCategory(category.id)}><CategoryIcon path={category.iconPath} image={null} /><span dir="auto">{category.name}</span></button>)}{items.some(item => item.featured && !item.soldOut) ? <button type="button" className={`${brand.chip} ${picks && !query ? brand.chipActive : ''}`} aria-current={picks && !query ? 'true' : undefined} onClick={() => { setPicks(true); setQuery(''); }}>{m.chefPicks}</button> : null}</nav></div>
      {query.trim() || picks ? <section className={styles.section} data-sf-module="sections" aria-label={query.trim() ? m.search : m.chefPicks}><div className={styles.sectionHead}><h3>{picks ? m.chefPicks : m.search}</h3><span role="status">{shown.length === 1 ? m.item : fill(m.items, {n:String(shown.length)})}</span></div>{shown.length ? <ProductCarousel key={picks ? 'picks' : 'search'} items={shown} m={m} locale={locale} label={query.trim() ? m.search : m.chefPicks} /> : <div className={styles.empty} role="status"><SearchIcon /><h3>{query.trim() ? <NoResultsTitle template={m.noResults} query={query.trim()} /> : m.emptyMenu}</h3><p>{m.tryOther}</p><button className={styles.promoCta} type="button" onClick={() => { setQuery(''); setPicks(false); }}>{m.browseMenu}</button></div>}</section> : null}
      <div hidden={Boolean(query.trim()) || picks} className={styles.menuSections}>{categories.map(category => <MenuSection key={category.id} category={category} items={items.filter(item => item.categoryId === category.id)} cardMode={cardMode} m={m} locale={locale} />)}</div>
    </section>}
    {cartOpen ? <dialog className={styles.cartDialog} ref={dialog} aria-label={m.cart}
      onCancel={() => setCartOpen(false)} onClickCapture={e => transferToProduct(e.target)}
      onKeyDownCapture={e => { if (e.key === 'Enter' || e.key === ' ') transferToProduct(e.target); }}
      onClick={e => { if (e.target === e.currentTarget) setCartOpen(false); }}>
      <button className={styles.cartClose} type="button" aria-label={m.close} onClick={() => setCartOpen(false)}><CloseIcon /></button>
      {cart}
      <div className={cartLine.drawerActions}>
        <button type="button" className={cartLine.browse} onClick={() => setCartOpen(false)} data-sf-continue-browsing="">
          {count ? addMore : m.browseMenu}
        </button>
        <Link className={styles.cartEdit} href={cartHref} prefetch={false}>{m.edit}</Link>
      </div>
    </dialog> : null}
  </>;
}
